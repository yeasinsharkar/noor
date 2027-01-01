import 'hijri.dart';

/// Ramadan countdown/status derived from the tabular Hijri calendar.
/// Moon sighting may shift real-world dates by one day; UI labels this.
class RamadanInfo {
  final HijriDate hijriToday;
  final bool isRamadan;

  /// Day of Ramadan (1..30) when [isRamadan], else 0.
  final int dayOfRamadan;

  /// Gregorian date of the next 1 Ramadan (or current one if in Ramadan).
  final DateTime ramadanStart;

  /// Whole days until [ramadanStart] (0 when Ramadan has begun).
  final int daysUntil;

  /// Hijri year of that Ramadan.
  final int ramadanYear;

  const RamadanInfo({
    required this.hijriToday,
    required this.isRamadan,
    required this.dayOfRamadan,
    required this.ramadanStart,
    required this.daysUntil,
    required this.ramadanYear,
  });
}

RamadanInfo ramadanInfo(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final h = gregorianToHijri(today);
  if (h.month == 9) {
    return RamadanInfo(
      hijriToday: h,
      isRamadan: true,
      dayOfRamadan: h.day,
      ramadanStart: hijriToGregorian(h.year, 9, 1),
      daysUntil: 0,
      ramadanYear: h.year,
    );
  }
  // Next Ramadan: same Hijri year if before Ramadan, else next year.
  final year = h.month < 9 ? h.year : h.year + 1;
  final start = hijriToGregorian(year, 9, 1);
  return RamadanInfo(
    hijriToday: h,
    isRamadan: false,
    dayOfRamadan: 0,
    ramadanStart: start,
    daysUntil: start.difference(today).inDays,
    ramadanYear: year,
  );
}

/// Odd nights of the last ten of Ramadan (21, 23, 25, 27, 29) as
/// Gregorian dates for [hijriYear] — nights on which Laylatul Qadr is
/// sought. The night begins at Maghrib of the previous evening.
List<DateTime> laylatulQadrNights(int hijriYear) => [
      for (final d in [21, 23, 25, 27, 29])
        hijriToGregorian(hijriYear, 9, d),
    ];

/// Count fasting days recorded in the tracker map within the Ramadan
/// month containing [anyDayInRamadan] (Gregorian). Tracker records are
/// keyed 'yyyy-MM-dd' with a 'fasting' bool.
int fastingCountInRamadan(
    Map<String, dynamic> tracker, DateTime anyDayInRamadan) {
  final h = gregorianToHijri(anyDayInRamadan);
  if (h.month != 9) return 0;
  var count = 0;
  final len = hijriMonthLength(h.year, 9);
  for (var d = 1; d <= len; d++) {
    final g = hijriToGregorian(h.year, 9, d);
    final key =
        '${g.year}-${g.month.toString().padLeft(2, '0')}-${g.day.toString().padLeft(2, '0')}';
    final rec = tracker[key];
    if (rec is Map && rec['fasting'] == true) count++;
  }
  return count;
}

/// Total fasting days recorded in the tracker (all time).
int totalFastingDays(Map<String, dynamic> tracker) {
  var count = 0;
  for (final rec in tracker.values) {
    if (rec is Map && rec['fasting'] == true) count++;
  }
  return count;
}
