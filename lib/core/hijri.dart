/// Tabular (arithmetic/civil) Hijri calendar conversion.
/// This is a calculated calendar: actual month starts depend on moon
/// sighting and may differ by one day. The UI labels it as such.
class HijriDate {
  final int year, month, day;
  const HijriDate(this.year, this.month, this.day);

  static const monthNamesBn = [
    'মুহাররম', 'সফর', 'রবিউল আউয়াল', 'রবিউস সানী', 'জুমাদাল উলা',
    'জুমাদাস সানিয়া', 'রজব', 'শাবান', 'রমজান', 'শাওয়াল', 'জিলকদ', 'জিলহজ'
  ];
  static const monthNamesEn = [
    'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi ath-Thani', 'Jumada al-Ula',
    'Jumada ath-Thaniyah', 'Rajab', "Sha'ban", 'Ramadan', 'Shawwal',
    "Dhul-Qa'dah", 'Dhul-Hijjah'
  ];

  String formatBn() => '$day ${monthNamesBn[month - 1]} $year হিজরি';
  String formatEn() => '$day ${monthNamesEn[month - 1]} $year AH';

  int get daysInMonth => hijriMonthLength(year, month);

  @override
  String toString() => '$year-$month-$day';
}

double _gregToJd(int y, int m, int d) {
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floor() +
      (30.6001 * (m + 1)).floor() +
      d +
      b -
      1524.5;
}

HijriDate gregorianToHijri(DateTime date) {
  // Epoch aligned so 19 Jul 2023 = 1 Muharram 1445 and
  // 11 Mar 2024 = 1 Ramadan 1445 (civil tabular calendar).
  var jd = (_gregToJd(date.year, date.month, date.day) + 1).floor() + 0.5;
  var l = jd - 1948440 + 10632;
  final n = ((l - 1) / 10631).floor();
  l = l - 10631 * n + 354;
  final j = (((10985 - l) / 5316).floor() * ((50 * l) / 17719).floor()) +
      ((l / 5670).floor() * ((43 * l) / 15238).floor());
  l = l -
      (((30 - j) / 15).floor() * ((17719 * j) / 50).floor()) -
      ((j / 16).floor() * ((15238 * j) / 43).floor()) +
      29;
  final m = ((24 * l) / 709).floor();
  final d = (l - ((709 * m) / 24).floor()).floor();
  final y = (30 * n + j - 30).floor();
  return HijriDate(y, m, d);
}

DateTime hijriToGregorian(int y, int m, int d) {
  final jd = d +
      (29.5 * (m - 1)).ceil() +
      (y - 1) * 354 +
      ((3 + 11 * y) / 30).floor() +
      1948439.5 -
      1; // JD noon convention
  // JD to Gregorian
  var l = (jd + 0.5).floor() + 68569;
  final n = ((4 * l) / 146097).floor();
  l = l - ((146097 * n + 3) / 4).floor();
  final i = ((4000 * (l + 1)) / 1461001).floor();
  l = l - ((1461 * i) / 4).floor() + 31;
  final j = ((80 * l) / 2447).floor();
  final day = l - ((2447 * j) / 80).floor();
  l = (j / 11).floor();
  final month = j + 2 - 12 * l;
  final year = 100 * (n - 49) + i + l;
  return DateTime(year, month, day);
}

bool isHijriLeapYear(int y) => ((11 * y + 14) % 30) < 11;

int hijriMonthLength(int y, int m) {
  if (m == 12) return isHijriLeapYear(y) ? 30 : 29;
  return m.isOdd ? 30 : 29;
}
