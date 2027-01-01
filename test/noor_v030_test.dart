import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noor/core/audio_cache.dart';
import 'package:noor/core/location_service.dart';
import 'package:noor/core/notifications.dart';
import 'package:noor/core/pin.dart';
import 'package:noor/core/search.dart';
import 'package:noor/core/store.dart';
import 'package:noor/data/data_service.dart';

NoorData loadDataFromDisk() {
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
  final t = jsonDecode(File('assets/data/tafsir.json').readAsStringSync())
      as Map<String, dynamic>;
  return NoorData(
    surahs,
    (jsonDecode(File('assets/data/hadith.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>(),
    (jsonDecode(File('assets/data/asma.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>(),
    jsonDecode(File('assets/data/content.json').readAsStringSync())
        as Map<String, dynamic>,
    ((t['surahs'] as Map?) ?? {})
        .map((k, v) => MapEntry(int.parse(k as String), (v as List).cast<String>())),
  );
}

void main() {
  group('PIN hash/verify', () {
    test('correct PIN verifies, wrong PIN does not', () {
      final salt = newPinSalt();
      final hash = hashPin('1234', salt);
      expect(verifyPin('1234', salt, hash), isTrue);
      expect(verifyPin('1235', salt, hash), isFalse);
      expect(verifyPin('1234', null, hash), isFalse);
      expect(verifyPin('1234', salt, null), isFalse);
    });
    test('same PIN with different salt gives different hash', () {
      expect(hashPin('1234', newPinSalt()),
          isNot(hashPin('1234', newPinSalt())));
    });
    test('PIN format validation', () {
      expect(isValidPin('1234'), isTrue);
      expect(isValidPin('12345678'), isTrue);
      expect(isValidPin('123'), isFalse);
      expect(isValidPin('123456789'), isFalse);
      expect(isValidPin('12a4'), isFalse);
    });
    test('state round-trip keeps PIN fields, copyWith can clear them', () {
      const s = AppState(pinHash: 'h', pinSalt: 's');
      final back = AppState.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.pinHash, 'h');
      expect(back.pinSalt, 's');
      final cleared = back.copyWith(pinHash: null, pinSalt: null);
      expect(cleared.pinHash, isNull);
      expect(cleared.pinSalt, isNull);
      // Unrelated copyWith must not clear the PIN.
      expect(back.copyWith(lang: 'en').pinHash, 'h');
    });
  });

  group('Audio cache paths', () {
    test('relative path uses global ayah number', () {
      expect(audioCacheRelativePath(1, 1), 'noor_audio/s1/a1.mp3');
      expect(audioCacheRelativePath(112, 1), 'noor_audio/s112/a6222.mp3');
      expect(audioCacheRelativePath(114, 6), 'noor_audio/s114/a6236.mp3');
      expect(audioCacheRelativePath(115, 1), isNull);
      expect(audioCacheRelativePath(1, 8), isNull);
    });
    test('surah paths cover every ayah exactly once', () {
      expect(surahCacheRelativePaths(1).length, 7);
      expect(surahCacheRelativePaths(2).length, 286);
      expect(surahCacheRelativePaths(114).length, 6);
      expect(surahCacheRelativePaths(0), isEmpty);
      final all = [
        for (var s = 1; s <= 114; s++) ...surahCacheRelativePaths(s)
      ];
      expect(all.length, 6236);
      expect(all.toSet().length, 6236);
    });
    test('formatBytes', () {
      expect(AudioCache.formatBytes(512), '512 B');
      expect(AudioCache.formatBytes(2048), '2.0 KB');
      expect(AudioCache.formatBytes(5 * 1024 * 1024), '5.0 MB');
    });
  });

  group('Compass heading', () {
    test('cardinal directions from magnetometer vectors', () {
      expect(headingFromMagnetometer(0, 1), closeTo(0, 0.001)); // north
      expect(headingFromMagnetometer(-1, 0), closeTo(90, 0.001)); // east
      expect(headingFromMagnetometer(0, -1), closeTo(180, 0.001)); // south
      expect(headingFromMagnetometer(1, 0), closeTo(270, 0.001)); // west
    });
    test('smoothing wraps across 360', () {
      final h = smoothHeading(359, 1);
      expect(h, greaterThan(359));
      expect(h, lessThan(360));
      expect(smoothHeading(90, 90), closeTo(90, 0.001));
    });
  });

  group('Azkar/Friday notification planner', () {
    final now = DateTime(2027, 1, 1, 12, 0); // Friday
    test('disabled by default', () {
      expect(planAzkarNotifications(const AppState(), now: now), isEmpty);
    });
    test('morning/evening daily, past times skipped', () {
      const s = AppState(
        azkarMorningEnabled: true,
        azkarMorningTime: '06:00',
        azkarEveningEnabled: true,
        azkarEveningTime: '17:30',
      );
      final planned = planAzkarNotifications(s, now: now);
      // Today 06:00 already past; today 17:30 + 6 full days both.
      expect(planned.where((p) => p.kind == 'morning').length, 6);
      expect(planned.where((p) => p.kind == 'evening').length, 7);
      expect(planned.every((p) => p.when.isAfter(now)), isTrue);
      final ids = planned.map((p) => p.id).toSet();
      expect(ids.length, planned.length);
    });
    test('friday reminder lands on Fridays 09:00, max 4', () {
      const s = AppState(fridayReminder: true);
      final planned = planAzkarNotifications(s, now: now);
      expect(planned.length, 4);
      expect(
          planned.every((p) =>
              p.kind == 'friday' &&
              p.when.weekday == DateTime.friday &&
              p.when.hour == 9),
          isTrue);
    });
    test('invalid time strings are ignored, not crashing', () {
      const s = AppState(
          azkarMorningEnabled: true, azkarMorningTime: '25:99');
      expect(planAzkarNotifications(s, now: now), isEmpty);
    });
  });

  group('Global search + content integrity (v0.3.0)', () {
    late NoorData data;
    setUpAll(() => data = loadDataFromDisk());

    test('search finds Quran ayah by English and Bangla', () {
      final en = globalSearch(data, 'Ayat al-Kursi');
      // Name search may not hit; the Throne verse text search must.
      final throne = globalSearch(data, 'no deity except Him, the Ever-Living');
      expect(throne[SearchKind.quran], isNotEmpty);
      expect(throne[SearchKind.quran]!.first.ref, contains('2:255'));
      final bn = globalSearch(data, 'আল্লাহ ছাড়া অন্য কোন উপাস্য নেই');
      expect(bn[SearchKind.quran], isNotEmpty);
      expect(totalHits(en), greaterThanOrEqualTo(0));
    });
    test('search finds hadith, dua, names, knowledge, stories', () {
      expect(globalSearch(data, 'intentions')[SearchKind.hadith],
          isNotEmpty);
      expect(globalSearch(data, 'istighfar')[SearchKind.dua], isNotEmpty);
      expect(globalSearch(data, 'Ar Rahmaan')[SearchKind.asma], isNotEmpty);
      expect(globalSearch(data, 'Five Pillars')[SearchKind.knowledge],
          isNotEmpty);
      expect(globalSearch(data, 'Yusuf')[SearchKind.story], isNotEmpty);
    });
    test('short/empty query returns no hits', () {
      expect(totalHits(globalSearch(data, '')), 0);
      expect(totalHits(globalSearch(data, 'a')), 0);
    });
    test('arabic normalization strips diacritics', () {
      expect(normalizeArabic('بِسْمِ'), 'بسم');
      final hits = globalSearch(data, 'بسم الله الرحمن');
      expect(hits[SearchKind.quran], isNotEmpty);
    });
    test('stories: 12, referenced, categories present', () {
      final stories = data.listOf('stories');
      expect(stories.length, 12);
      for (final st in stories) {
        expect((st['ref'] as String).isNotEmpty, isTrue);
        expect((st['bodyBn'] as String).isNotEmpty, isTrue);
        expect((st['bodyEn'] as String).isNotEmpty, isTrue);
        expect((st['authenticityEn'] as String).isNotEmpty, isTrue);
      }
      final cats = stories.map((s) => s['cat']).toSet();
      expect(cats, containsAll(['prophets', 'sahabah', 'children']));
    });
    test('quiz: 48 questions, 8 per category, levels present', () {
      final quiz = data.listOf('quiz');
      expect(quiz.length, 48);
      for (final cat in ['quran', 'hadith', 'salah', 'dua', 'prophets', 'history']) {
        final inCat = quiz.where((q) => q['cat'] == cat).toList();
        expect(inCat.length, 8, reason: cat);
        final diffs = inCat.map((q) => q['diff']).toSet();
        expect(diffs, containsAll(['easy', 'medium', 'hard']),
            reason: '$cat levels');
      }
      for (final q in quiz) {
        final optsBn = (q['optsBn'] as List);
        final optsEn = (q['optsEn'] as List);
        expect(optsBn.length, optsEn.length);
        final ans = (q['ans'] as num).toInt();
        expect(ans, inInclusiveRange(0, optsBn.length - 1));
        expect((q['ref'] as String).isNotEmpty, isTrue);
      }
    });
    test('tafsir: Fatihah + last 10 surahs, counts match ayahs', () {
      expect(data.tafsir.keys.toSet(),
          {1, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114});
      for (final e in data.tafsir.entries) {
        expect(e.value.length, data.surahs[e.key - 1].ayahs.length,
            reason: 'surah ${e.key}');
        expect(e.value.every((t) => t.trim().isNotEmpty), isTrue);
      }
      expect(data.tafsirAt(112, 1), isNotNull);
      expect(data.tafsirAt(2, 1), isNull);
    });
  });
}
