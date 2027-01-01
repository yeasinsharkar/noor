import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:noor/core/hijri.dart';
import 'package:noor/core/prayer_calc.dart';
import 'package:noor/core/zakat.dart';

void main() {
  group('Prayer calculation (Jamalpur, Karachi, Hanafi)', () {
    final t = computePrayerTimes(
      date: DateTime(2027, 1, 1),
      lat: 24.9196,
      lng: 89.9376,
      tzOffsetHours: 6,
      method: methodById('karachi'),
      asrFactor: 2,
    );
    test('times are ordered through the day', () {
      expect(t.fajr.isBefore(t.sunrise), isTrue);
      expect(t.sunrise.isBefore(t.dhuhr), isTrue);
      expect(t.dhuhr.isBefore(t.asr), isTrue);
      expect(t.asr.isBefore(t.maghrib), isTrue);
      expect(t.maghrib.isBefore(t.isha), isTrue);
    });
    test('Fajr in plausible winter window (04:50–05:50)', () {
      final mins = t.fajr.hour * 60 + t.fajr.minute;
      expect(mins, inInclusiveRange(290, 350));
    });
    test('Maghrib in plausible winter window (17:00–17:50)', () {
      final mins = t.maghrib.hour * 60 + t.maghrib.minute;
      expect(mins, inInclusiveRange(1020, 1070));
    });
    test('Hanafi Asr is later than Shafi Asr', () {
      final shafi = computePrayerTimes(
        date: DateTime(2027, 1, 1),
        lat: 24.9196,
        lng: 89.9376,
        tzOffsetHours: 6,
        method: methodById('karachi'),
        asrFactor: 1,
      );
      expect(t.asr.isAfter(shafi.asr), isTrue);
    });
  });

  group('Qibla', () {
    test('Jamalpur bearing ~276 degrees (west-northwest)', () {
      expect(qiblaBearing(24.9196, 89.9376), closeTo(276.4, 1.5));
    });
    test('Dhaka bearing ~277 degrees', () {
      expect(qiblaBearing(23.8103, 90.4125), closeTo(277.5, 1.5));
    });
  });

  group('Hijri tabular conversion', () {
    test('19 Jul 2023 = 1 Muharram 1445', () {
      final h = gregorianToHijri(DateTime(2023, 7, 19));
      expect((h.year, h.month, h.day), (1445, 1, 1));
    });
    test('11 Mar 2024 = 1 Ramadan 1445', () {
      final h = gregorianToHijri(DateTime(2024, 3, 11));
      expect((h.year, h.month, h.day), (1445, 9, 1));
    });
    test('round trip Hijri -> Gregorian -> Hijri', () {
      final g = hijriToGregorian(1448, 9, 1);
      final h = gregorianToHijri(g);
      expect((h.year, h.month, h.day), (1448, 9, 1));
    });
  });

  group('Zakat', () {
    test('2.5% above nisab', () {
      final r = calculateZakat(
        cash: 1000000,
        goldGrams: 0,
        goldPricePerGram: 10000,
        silverGrams: 0,
        silverPricePerGram: 150,
        businessAssets: 0,
        debts: 0,
        useSilverNisab: false,
      );
      expect(r.liable, isTrue);
      expect(r.zakatDue, closeTo(25000, 0.01));
    });
    test('below nisab not liable', () {
      final r = calculateZakat(
        cash: 10000,
        goldGrams: 0,
        goldPricePerGram: 10000,
        silverGrams: 0,
        silverPricePerGram: 150,
        businessAssets: 0,
        debts: 0,
        useSilverNisab: false,
      );
      expect(r.liable, isFalse);
      expect(r.zakatDue, 0);
    });
  });

  group('Bundled Quran dataset integrity', () {
    final raw = File('assets/data/quran.json').readAsStringSync();
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final surahs = data['surahs'] as List;
    test('114 surahs, 6236 ayahs', () {
      expect(surahs.length, 114);
      final total = surahs.fold<int>(
          0, (sum, s) => sum + ((s as Map)['ayahs'] as List).length);
      expect(total, 6236);
    });
    test('Al-Fatihah 7 ayahs, Al-Baqarah 286, Ya-Sin 83', () {
      int count(int n) =>
          ((surahs[n - 1] as Map)['ayahs'] as List).length;
      expect(count(1), 7);
      expect(count(2), 286);
      expect(count(36), 83);
      expect(count(114), 6);
    });
    test('every ayah has Arabic, Bangla and English', () {
      for (final s in surahs) {
        for (final a in (s as Map)['ayahs'] as List) {
          final m = a as Map;
          expect((m['ar'] as String).isNotEmpty, isTrue);
          expect((m['bn'] as String).isNotEmpty, isTrue);
          expect((m['en'] as String).isNotEmpty, isTrue);
        }
      }
    });
  });

  group('Bundled content integrity', () {
    test('99 names, hadith with references', () {
      final asma = jsonDecode(
          File('assets/data/asma.json').readAsStringSync()) as List;
      expect(asma.length, 99);
      final hadith = jsonDecode(
          File('assets/data/hadith.json').readAsStringSync()) as List;
      expect(hadith.length, greaterThanOrEqualTo(15));
      for (final h in hadith) {
        expect((h as Map)['collection'], isNotEmpty);
        expect(h['number'], isNotNull);
        expect((h['en'] as String).isNotEmpty, isTrue);
      }
    });
  });
}
