import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noor/core/assistant.dart';
import 'package:noor/core/mosque.dart';
import 'package:noor/core/planner.dart';
import 'package:noor/core/store.dart';
import 'package:noor/data/data_service.dart';
import 'package:noor/features/wallpapers.dart';

NoorData loadData() {
  final q = jsonDecode(File('assets/data/quran.json').readAsStringSync())
      as Map<String, dynamic>;
  final surahs = (q['surahs'] as List).map((s) {
    final m = s as Map<String, dynamic>;
    return Surah(
      m['n'] as int,
      m['nameAr'] as String,
      m['nameEn'] as String,
      m['nameTr'] as String,
      m['rev'] as String,
      (m['ayahs'] as List).map((a) {
        final am = a as Map<String, dynamic>;
        return Ayah(am['ar'] as String, am['en'] as String,
            am['bn'] as String, (am['juz'] as num).toInt());
      }).toList(),
    );
  }).toList();
  return NoorData(
    surahs,
    (jsonDecode(File('assets/data/hadith.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>(),
    (jsonDecode(File('assets/data/asma.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>(),
    jsonDecode(File('assets/data/content.json').readAsStringSync())
        as Map<String, dynamic>,
  );
}

void main() {
  final data = loadData();

  group('Word-by-word dataset integrity', () {
    final raw = File('assets/data/wordbyword.json');
    test('asset exists with Al-Fatihah + Juz 30 coverage', () {
      expect(raw.existsSync(), isTrue,
          reason: 'wordbyword.json must be bundled');
      final w = jsonDecode(raw.readAsStringSync()) as Map<String, dynamic>;
      final surahs = (w['surahs'] as Map).cast<String, dynamic>();
      expect(surahs.containsKey('1'), isTrue);
      for (var s = 78; s <= 114; s++) {
        expect(surahs.containsKey('$s'), isTrue, reason: 'surah $s missing');
      }
    });
    test('ayah counts match bundled Quran, every ayah has words', () {
      final w = jsonDecode(raw.readAsStringSync()) as Map<String, dynamic>;
      final surahs = (w['surahs'] as Map).cast<String, dynamic>();
      var totalWords = 0;
      surahs.forEach((key, value) {
        final n = int.parse(key);
        final ayahs = value as List;
        expect(ayahs.length, data.surahs[n - 1].ayahs.length,
            reason: 'surah $n ayah count mismatch');
        for (final ayah in ayahs) {
          final words = ayah as List;
          expect(words, isNotEmpty);
          for (final word in words) {
            final m = (word as Map).cast<String, dynamic>();
            expect((m['ar'] as String).isNotEmpty, isTrue);
            totalWords++;
          }
        }
      });
      expect(totalWords, greaterThan(1500));
    });
  });

  group('Source-based assistant', () {
    test('keywords strip stop words (EN + BN)', () {
      expect(assistantKeywords('What does the Quran say about patience?'),
          contains('patience'));
      expect(assistantKeywords('ধৈর্য সম্পর্কে কুরআন কী বলে?'),
          contains('ধৈর্য'));
    });
    test('answer cites sources for a known topic', () {
      final a = answerFromSources(data, 'patience');
      expect(a.found, isTrue);
      expect(a.hits, isNotEmpty);
      for (final h in a.hits) {
        expect(h.ref.isNotEmpty, isTrue);
      }
    });
    test('no match returns honest not-found, never invents', () {
      final a = answerFromSources(data, 'zxqwkj nonexistenttopic');
      expect(a.found, isFalse);
      expect(a.hits, isEmpty);
    });
    test('empty/stop-only question returns not-found', () {
      expect(answerFromSources(data, 'what is it?').found, isFalse);
    });
  });

  group('Planner / journals / sadaqah models', () {
    test('records round-trip through AppState JSON (export included)', () {
      final state = AppState(
        plannerTasks: [makeTask('2027-01-01', 'fajr', 'Read Quran')],
        journalEntries: [
          makeJournal('2027-01-01', 'deeds', 'Helped a neighbour'),
          makeJournal('2027-01-01', 'gratitude', 'Family health'),
        ],
        sadaqahRecords: [makeSadaqah('2027-01-01', 500, 'General', '')],
        qurbaniDone: {'budget'},
        showWordByWord: true,
      );
      final back = AppState.fromJson(
          jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>);
      expect(back.plannerTasks.single['title'], 'Read Quran');
      expect(back.journalEntries.length, 2);
      expect(back.sadaqahRecords.single['amount'], 500);
      expect(back.qurbaniDone, contains('budget'));
      expect(back.showWordByWord, isTrue);
    });
    test('v0.3 state JSON still loads (backward compatible)', () {
      final back = AppState.fromJson({'lang': 'both', 'onboarded': true});
      expect(back.plannerTasks, isEmpty);
      expect(back.journalEntries, isEmpty);
      expect(back.sadaqahRecords, isEmpty);
    });
    test('sadaqah total sums records', () {
      expect(
          sadaqahTotal([
            makeSadaqah('2027-01-01', 100, 'General', ''),
            makeSadaqah('2027-01-02', 250.5, 'Mosque', ''),
          ]),
          350.5);
    });
    test('weekly report aggregates tracker', () {
      final keys = last7DateKeys(DateTime(2027, 1, 7));
      expect(keys.length, 7);
      expect(keys.first, '2027-01-01');
      expect(keys.last, '2027-01-07');
      final tracker = {
        '2027-01-07': {
          'prayers': [true, true, true, true, false],
          'quranPages': 4,
          'fasting': true,
        },
        '2027-01-06': {
          'prayers': [true, true, false, false, false],
          'quranPages': 2,
          'fasting': false,
        },
      };
      final r = weeklyReport(tracker, keys);
      expect(r.prayersDone, 6);
      expect(r.quranPages, 6);
      expect(r.fastingDays, 1);
      expect(r.daysTracked, 2);
      expect(r.prayerPercent, closeTo(0.6, 0.001));
    });
  });

  group('Wallpaper text sources', () {
    test('every spec resolves verified text with a reference', () {
      for (final spec in wallpaperSpecs) {
        final (ar, bn, en, ref) = wallpaperText(data, spec);
        expect(ar.isNotEmpty, isTrue, reason: spec.id);
        expect(bn.isNotEmpty && en.isNotEmpty, isTrue, reason: spec.id);
        expect(ref.isNotEmpty, isTrue, reason: spec.id);
      }
    });
  });

  group('Mosque finder (Overpass parsing)', () {
    test('haversine sanity: Jamalpur to Dhaka ~140km', () {
      final d = haversineKm(24.9196, 89.9376, 23.8103, 90.4125);
      expect(d, inInclusiveRange(120, 165));
    });
    test('parses nodes/ways, sorts by distance, flags mosques', () {
      final fixture = {
        'elements': [
          {
            'type': 'way',
            'center': {'lat': 24.93, 'lon': 89.95},
            'tags': {
              'amenity': 'place_of_worship',
              'religion': 'muslim',
              'name': 'Far Mosque'
            },
          },
          {
            'type': 'node',
            'lat': 24.9200,
            'lon': 89.9380,
            'tags': {
              'amenity': 'place_of_worship',
              'religion': 'muslim',
              'name': 'Near Mosque'
            },
          },
          {
            'type': 'node',
            'lat': 24.9210,
            'lon': 89.9390,
            'tags': {
              'amenity': 'restaurant',
              'diet:halal': 'yes',
              'name': 'Halal Kitchen'
            },
          },
          {'type': 'node', 'tags': <String, dynamic>{}}, // no coords: skipped
        ],
      };
      final r = parseOverpass(fixture, 24.9196, 89.9376);
      expect(r.length, 3);
      expect(r.first.name, 'Near Mosque');
      expect(r.first.isMosque, isTrue);
      expect(r.where((e) => !e.isMosque).single.name, 'Halal Kitchen');
    });
    test('query targets muslim worship + halal diet tags', () {
      final q = overpassQuery(24.9196, 89.9376, 5000);
      expect(q, contains('place_of_worship'));
      expect(q, contains('diet:halal'));
      expect(q, contains('around:5000'));
    });
  });
}
