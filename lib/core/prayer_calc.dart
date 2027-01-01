import 'dart:math' as math;

/// Offline prayer-time calculation (PrayTimes-style solar algorithm).
/// No network or API is used. Angles are the published conventions of
/// each calculation authority.
class CalcMethod {
  final String id;
  final String nameEn;
  final String nameBn;
  final double fajrAngle;
  final double ishaAngle; // ignored when ishaMinutes > 0
  final int ishaMinutes; // minutes after Maghrib (e.g. Umm al-Qura)
  const CalcMethod(this.id, this.nameEn, this.nameBn, this.fajrAngle,
      this.ishaAngle,
      [this.ishaMinutes = 0]);
}

const calcMethods = <CalcMethod>[
  CalcMethod('karachi', 'Univ. of Islamic Sciences, Karachi',
      'করাচি বিশ্ববিদ্যালয়', 18, 18),
  CalcMethod('mwl', 'Muslim World League', 'মুসলিম ওয়ার্ল্ড লীগ', 18, 17),
  CalcMethod('isna', 'ISNA (North America)', 'ইসনা (উত্তর আমেরিকা)', 15, 15),
  CalcMethod(
      'egypt', 'Egyptian General Authority', 'মিশরীয় কর্তৃপক্ষ', 19.5, 17.5),
  CalcMethod('makkah', 'Umm al-Qura, Makkah', 'উম্মুল কুরা, মক্কা', 18.5, 0, 90),
  CalcMethod('diyanet', 'Diyanet, Türkiye', 'দিয়ানেত, তুরস্ক', 18, 17),
  CalcMethod('kuwait', 'Kuwait', 'কুয়েত', 18, 17.5),
  CalcMethod('qatar', 'Qatar', 'কাতার', 18, 0, 90),
  CalcMethod('singapore', 'Singapore (MUIS)', 'সিঙ্গাপুর', 20, 18),
  CalcMethod('tehran', 'Tehran', 'তেহরান', 17.7, 14),
];

CalcMethod methodById(String id) =>
    calcMethods.firstWhere((m) => m.id == id, orElse: () => calcMethods.first);

class PrayerTimes {
  final DateTime fajr, sunrise, dhuhr, asr, maghrib, isha;
  const PrayerTimes(
      this.fajr, this.sunrise, this.dhuhr, this.asr, this.maghrib, this.isha);

  List<(String, String, DateTime)> get ordered => [
        ('ফজর', 'Fajr', fajr),
        ('সূর্যোদয়', 'Sunrise', sunrise),
        ('যোহর', 'Dhuhr', dhuhr),
        ('আসর', 'Asr', asr),
        ('মাগরিব', 'Maghrib', maghrib),
        ('ইশা', 'Isha', isha),
      ];
}

double _dtr(double d) => d * math.pi / 180;
double _rtd(double r) => r * 180 / math.pi;
double _fix(double a, double b) => a - b * (a / b).floorToDouble();
double _fixAngle(double a) => _fix(a, 360);
double _fixHour(double a) => _fix(a, 24);

double _julianDay(int y, int m, int d) {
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

/// Sun declination (deg) and equation of time (hours) for a Julian day.
(double, double) _sunPosition(double jd) {
  final d = jd - 2451545.0;
  final g = _fixAngle(357.529 + 0.98560028 * d);
  final q = _fixAngle(280.459 + 0.98564736 * d);
  final l = _fixAngle(
      q + 1.915 * math.sin(_dtr(g)) + 0.020 * math.sin(_dtr(2 * g)));
  final e = 23.439 - 0.00000036 * d;
  var ra = _rtd(math.atan2(
          math.cos(_dtr(e)) * math.sin(_dtr(l)), math.cos(_dtr(l)))) /
      15;
  ra = _fixHour(ra);
  final decl = _rtd(math.asin(math.sin(_dtr(e)) * math.sin(_dtr(l))));
  final eqt = q / 15 - ra;
  return (decl, eqt);
}

/// Hour angle (in hours) for the sun reaching [angle] below/above horizon.
/// [angle] negative = below horizon (twilight), positive handled by caller.
double _hourAngle(double angle, double lat, double decl) {
  final cosH = (-math.sin(_dtr(angle)) -
          math.sin(_dtr(decl)) * math.sin(_dtr(lat))) /
      (math.cos(_dtr(decl)) * math.cos(_dtr(lat)));
  if (cosH < -1 || cosH > 1) return double.nan;
  return _rtd(math.acos(cosH)) / 15;
}

/// Compute prayer times for [date] (local date at the location).
/// [tzOffsetHours] is the location's UTC offset (e.g. 6 for Asia/Dhaka).
/// [asrFactor] 1 = Shafi'i/Maliki/Hanbali, 2 = Hanafi.
/// [adjustments] minutes added per prayer name (fajr, sunrise, ...).
PrayerTimes computePrayerTimes({
  required DateTime date,
  required double lat,
  required double lng,
  required double tzOffsetHours,
  required CalcMethod method,
  int asrFactor = 2,
  Map<String, int> adjustments = const {},
}) {
  final jd = _julianDay(date.year, date.month, date.day) - lng / (15 * 24);
  final (decl, eqt) = _sunPosition(jd);
  final noon = _fixHour(12 - eqt); // solar noon in "sun time"
  // Convert sun-time hours to local clock hours.
  double toLocal(double h) => h + tzOffsetHours - lng / 15;

  final fajrH = noon - _hourAngle(method.fajrAngle, lat, decl);
  final sunriseH = noon - _hourAngle(0.833, lat, decl);
  final maghribH = noon + _hourAngle(0.833, lat, decl);
  final ishaH = method.ishaMinutes > 0
      ? maghribH + method.ishaMinutes / 60
      : noon + _hourAngle(method.ishaAngle, lat, decl);

  // Asr: sun altitude whose shadow = asrFactor * object + noon shadow.
  final asrAlt = _rtd(math.atan(
      1 / (asrFactor + math.tan(_dtr((lat - decl).abs())))));
  final cosH = (math.sin(_dtr(asrAlt)) -
          math.sin(_dtr(decl)) * math.sin(_dtr(lat))) /
      (math.cos(_dtr(decl)) * math.cos(_dtr(lat)));
  final asrH = noon + _rtd(math.acos(cosH.clamp(-1, 1))) / 15;

  DateTime at(double hours, String key) {
    var h = toLocal(hours);
    if (h.isNaN) h = 12; // polar fallback; UI labels times as calculated
    final totalMinutes = (h * 60).round() + (adjustments[key] ?? 0);
    return DateTime(date.year, date.month, date.day)
        .add(Duration(minutes: totalMinutes));
  }

  return PrayerTimes(
    at(fajrH, 'fajr'),
    at(sunriseH, 'sunrise'),
    at(noon, 'dhuhr'),
    at(asrH, 'asr'),
    at(maghribH, 'maghrib'),
    at(ishaH, 'isha'),
  );
}

/// Qibla bearing in degrees clockwise from true north.
double qiblaBearing(double lat, double lng) {
  const kaabaLat = 21.4225;
  const kaabaLng = 39.8262;
  final dLng = _dtr(kaabaLng - lng);
  final y = math.sin(dLng);
  final x = math.cos(_dtr(lat)) * math.tan(_dtr(kaabaLat)) -
      math.sin(_dtr(lat)) * math.cos(dLng);
  return _fixAngle(_rtd(math.atan2(y, x)));
}

String compassPoint(double bearing, {required bool bangla}) {
  const en = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  const bn = ['উত্তর', 'উত্তর-পূর্ব', 'পূর্ব', 'দক্ষিণ-পূর্ব', 'দক্ষিণ', 'দক্ষিণ-পশ্চিম', 'পশ্চিম', 'উত্তর-পশ্চিম'];
  final i = ((bearing + 22.5) / 45).floor() % 8;
  return bangla ? bn[i] : en[i];
}
