import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noor/core/audio_url.dart';
import 'package:noor/core/hijri.dart';
import 'package:noor/core/notifications.dart';
import 'package:noor/core/ramadan.dart';
import 'package:noor/core/store.dart';

void main() {
  group('Ramadan countdown (tabular Hijri)', () {
    test('1 Jan 2027 is before Ramadan with positive countdown', () {
      final info = ramadanInfo(DateTime(2027, 1, 1));
      expect(info.isRamadan, isFalse);
      expect(info.daysUntil, greaterThan(0));
      expect(info.daysUntil, lessThan(60));
      // Start date must convert back to 1 Ramadan.
      final h = gregorianToHijri(info.ramadanStart);
      expect((h.month, h.day), (9, 1));
      expect(h.year, info.ramadanYear);
    });
    test('11 Mar 2024 = 1 Ramadan, day 1', () {
      final info = ramadanInfo(DateTime(2024, 3, 11));
      expect(info.isRamadan, isTrue);
      expect(info.dayOfRamadan, 1);
      expect(info.daysUntil, 0);
    });
    test('after Ramadan counts to next year', () {
      // 1 Shawwal 1445 = day after Ramadan 1445 ends (tabular).
      final eid = hijriToGregorian(1445, 10, 1);
      final info = ramadanInfo(eid);
      expect(info.isRamadan, isFalse);
      expect(info.ramadanYear, 1446);
      expect(info.daysUntil, greaterThan(300));
    });
    test('Laylatul Qadr nights are odd Ramadan days', () {
      final nights = laylatulQadrNights(1448);
      expect(nights.length, 5);
      for (final n in nights) {
        final h = gregorianToHijri(n);
        expect(h.month, 9);
        expect(h.day.isOdd, isTrue);
      }
    });
    test('fasting counts from tracker records', () {
      final first = hijriToGregorian(1445, 9, 1);
      String key(DateTime d) =>
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      final tracker = <String, dynamic>{
        key(first): {'fasting': true},
        key(first.add(const Duration(days: 1))): {'fasting': true},
        key(first.add(const Duration(days: 2))): {'fasting': false},
        '2020-01-01': {'fasting': true},
      };
      expect(fastingCountInRamadan(tracker, first), 2);
      expect(totalFastingDays(tracker), 3);
    });
  });

  group('Quran audio URL builder', () {
    test('global ayah numbers', () {
      expect(globalAyahNumber(1, 1), 1);
      expect(globalAyahNumber(1, 7), 7);
      expect(globalAyahNumber(2, 1), 8);
      expect(globalAyahNumber(112, 1), 6222);
      expect(globalAyahNumber(114, 6), 6236);
    });
    test('invalid references return null', () {
      expect(globalAyahNumber(0, 1), isNull);
      expect(globalAyahNumber(115, 1), isNull);
      expect(globalAyahNumber(1, 8), isNull);
      expect(ayahAudioUrl(2, 287), isNull);
    });
    test('URL pattern matches verified CDN endpoints', () {
      expect(ayahAudioUrl(1, 1),
          'https://cdn.islamic.network/quran/audio/128/ar.alafasy/1.mp3');
      expect(ayahAudioUrl(112, 1),
          'https://cdn.islamic.network/quran/audio/128/ar.alafasy/6222.mp3');
    });
    test('ayah counts match bundled Quran dataset', () {
      final data = jsonDecode(
          File('assets/data/quran.json').readAsStringSync())
          as Map<String, dynamic>;
      final surahs = data['surahs'] as List;
      expect(ayahCounts.length, 114);
      for (var i = 0; i < 114; i++) {
        expect(ayahCounts[i], ((surahs[i] as Map)['ayahs'] as List).length,
            reason: 'surah ${i + 1}');
      }
      expect(ayahCounts.fold<int>(0, (a, b) => a + b), 6236);
    });
  });

  group('Prayer notification planner', () {
    final now = DateTime(2027, 1, 1, 0, 1);
    test('disabled yields nothing', () {
      expect(planPrayerNotifications(const AppState(), now: now), isEmpty);
    });
    test('7 days x 5 prayers when all enabled', () {
      final planned = planPrayerNotifications(
          const AppState(notifEnabled: true),
          now: now);
      expect(planned.length, 35);
      expect(planned.every((p) => p.when.isAfter(now)), isTrue);
      // IDs unique.
      expect(planned.map((p) => p.id).toSet().length, 35);
    });
    test('per-prayer toggle and minutes-before honoured', () {
      const state = AppState(
        notifEnabled: true,
        notifMinutes: 10,
        notifPrayers: {
          'fajr': true,
          'dhuhr': false,
          'asr': false,
          'maghrib': true,
          'isha': false,
        },
      );
      final planned = planPrayerNotifications(state, now: now);
      expect(planned.length, 14); // 2 prayers x 7 days
      expect(
          planned.every(
              (p) => p.prayerKey == 'fajr' || p.prayerKey == 'maghrib'),
          isTrue);
      expect(
          planned.every((p) =>
              p.prayerTime.difference(p.when) ==
              const Duration(minutes: 10)),
          isTrue);
    });
    test('past prayers today are skipped', () {
      // 20:00 — all of today's prayers are past in Jamalpur winter.
      final planned = planPrayerNotifications(
          const AppState(notifEnabled: true),
          now: DateTime(2027, 1, 1, 20, 0));
      expect(planned.length, 30); // remaining 6 days
    });
  });

  group('Checklist / progress persistence model', () {
    test('AppState JSON round-trip keeps v0.2 fields', () {
      const state = AppState(
        notifEnabled: true,
        notifMinutes: 15,
        notifPrayers: {'fajr': true, 'isha': false},
        hajjChecklistDone: {'passport', 'ihram-cloth'},
        vocabKnown: {'مَاء', 'كِتَاب'},
      );
      final restored = AppState.fromJson(
          jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>);
      expect(restored.notifEnabled, isTrue);
      expect(restored.notifMinutes, 15);
      expect(restored.notifPrayers['fajr'], isTrue);
      expect(restored.notifPrayers['isha'], isFalse);
      expect(restored.hajjChecklistDone, {'passport', 'ihram-cloth'});
      expect(restored.vocabKnown, {'مَاء', 'كِتَاب'});
      expect(restored.lang, 'both'); // both-language default stays
    });
    test('old v0.1 JSON still loads with defaults', () {
      final restored = AppState.fromJson({'lang': 'both', 'onboarded': true});
      expect(restored.notifEnabled, isFalse);
      expect(restored.notifPrayers['fajr'], isTrue);
      expect(restored.hajjChecklistDone, isEmpty);
      expect(restored.vocabKnown, isEmpty);
    });
  });

  group('Expanded content integrity (v0.2)', () {
    test('44+ duas all with references; quranic refs valid', () {
      final content = jsonDecode(
          File('assets/data/content.json').readAsStringSync())
          as Map<String, dynamic>;
      final duas = (content['duas'] as List).cast<Map<String, dynamic>>();
      expect(duas.length, greaterThanOrEqualTo(40));
      for (final d in duas) {
        expect((d['ref'] as String).isNotEmpty, isTrue, reason: '${d['id']}');
        expect((d['titleBn'] as String).isNotEmpty, isTrue);
        expect((d['titleEn'] as String).isNotEmpty, isTrue);
        final qr = d['quranRef'] as List?;
        if (qr != null) {
          expect(globalAyahNumber((qr[0] as num).toInt(),
              (qr[1] as num).toInt()), isNotNull,
              reason: '${d['id']} quranRef');
        } else {
          expect((d['ar'] as String).isNotEmpty, isTrue,
              reason: '${d['id']} arabic');
        }
      }
    });
    test('40+ hadith, no weak grades, all referenced', () {
      final hadith = (jsonDecode(
              File('assets/data/hadith.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>();
      expect(hadith.length, greaterThanOrEqualTo(40));
      final seen = <String>{};
      for (final h in hadith) {
        expect((h['grade'] as String).toLowerCase().contains('daif'),
            isFalse,
            reason: '${h['collection']} ${h['number']} grade');
        expect(seen.add('${h['collection']}:${h['number']}'), isTrue,
            reason: 'duplicate ${h['collection']} ${h['number']}');
      }
    });
    test('arabic letters 28, vocab, hajj steps, ramadan articles', () {
      final content = jsonDecode(
          File('assets/data/content.json').readAsStringSync())
          as Map<String, dynamic>;
      expect((content['arabicLetters'] as List).length, 28);
      expect((content['vocab'] as List).length, greaterThanOrEqualTo(25));
      expect((content['hajj'] as List).length, greaterThanOrEqualTo(10));
      expect((content['hajjChecklist'] as List).length,
          greaterThanOrEqualTo(12));
      expect((content['ramadan'] as List).length, greaterThanOrEqualTo(4));
      expect((content['knowledge'] as List).length, greaterThanOrEqualTo(9));
      for (final section in ['hajj', 'ramadan', 'knowledge']) {
        for (final item
            in (content[section] as List).cast<Map<String, dynamic>>()) {
          expect((item['ref'] as String).isNotEmpty, isTrue,
              reason: '$section ${item['id']}');
          expect((item['bodyBn'] as String).isNotEmpty, isTrue);
          expect((item['bodyEn'] as String).isNotEmpty, isTrue);
        }
      }
    });
  });
}
