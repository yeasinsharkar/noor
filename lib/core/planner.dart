/// Smart planner / journals / sadaqah pure logic (v0.4.0).
/// Records are plain JSON maps persisted in AppState (export included).

/// Prayer blocks a day is planned around.
const plannerBlocks = [
  ('fajr', 'ফজরের পর', 'After Fajr'),
  ('dhuhr', 'যোহরের আগে/পরে', 'Around Dhuhr'),
  ('asr', 'আসরের পর', 'After Asr'),
  ('maghrib', 'মাগরিবের পর', 'After Maghrib'),
  ('isha', 'ইশার পর', 'After Isha'),
];

String newRecordId() =>
    DateTime.now().microsecondsSinceEpoch.toRadixString(36);

Map<String, dynamic> makeTask(String date, String block, String title) =>
    {'id': newRecordId(), 'date': date, 'block': block, 'title': title, 'done': false};

Map<String, dynamic> makeJournal(String date, String kind, String text) =>
    {'id': newRecordId(), 'date': date, 'kind': kind, 'text': text};

Map<String, dynamic> makeSadaqah(
        String date, double amount, String category, String note) =>
    {
      'id': newRecordId(),
      'date': date,
      'amount': amount,
      'category': category,
      'note': note,
    };

double sadaqahTotal(List<Map<String, dynamic>> records) => records.fold(
    0.0, (sum, r) => sum + ((r['amount'] as num?)?.toDouble() ?? 0));

class WeeklyReport {
  final int prayersDone; // of 35
  final int quranPages;
  final int fastingDays;
  final int daysTracked;
  const WeeklyReport(
      this.prayersDone, this.quranPages, this.fastingDays, this.daysTracked);
  double get prayerPercent =>
      daysTracked == 0 ? 0 : prayersDone / (daysTracked * 5);
}

/// Summarise the last 7 days (including [todayKey]) from tracker records.
/// [dateKeys] are the 7 yyyy-MM-dd keys, oldest first.
WeeklyReport weeklyReport(
    Map<String, dynamic> tracker, List<String> dateKeys) {
  var prayers = 0, pages = 0, fasting = 0, tracked = 0;
  for (final key in dateKeys) {
    final r = tracker[key];
    if (r is! Map) continue;
    tracked++;
    final p = (r['prayers'] as List?) ?? const [];
    prayers += p.where((e) => e == true).length;
    pages += (r['quranPages'] as num?)?.toInt() ?? 0;
    if (r['fasting'] == true) fasting++;
  }
  return WeeklyReport(prayers, pages, fasting, tracked);
}

List<String> last7DateKeys(DateTime today) => List.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    });
