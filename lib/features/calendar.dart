import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/hijri.dart';
import '../widgets/common.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _State();
}

class _State extends ConsumerState<CalendarScreen> {
  late HijriDate shown;
  DateTime? convertedGreg;
  HijriDate? convertedHijri;

  @override
  void initState() {
    super.initState();
    shown = gregorianToHijri(DateTime.now());
  }

  void _shiftMonth(int delta) {
    var y = shown.year;
    var m = shown.month + delta;
    if (m < 1) {
      m = 12;
      y--;
    }
    if (m > 12) {
      m = 1;
      y++;
    }
    setState(() => shown = HijriDate(y, m, 1));
  }

  @override
  Widget build(BuildContext context) {
    final l = langOf(ref);
    final today = gregorianToHijri(DateTime.now());
    final firstGreg = hijriToGregorian(shown.year, shown.month, 1);
    final startWeekday = firstGreg.weekday % 7; // Sunday = 0
    final days = hijriMonthLength(shown.year, shown.month);

    return Scaffold(
      appBar: AppBar(title: Text(l.t('ইসলামিক ক্যালেন্ডার', 'Islamic Calendar'))),
      body: DataGate(builder: (data) {
        final events = data.listOf('events');
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _shiftMonth(-1)),
                Expanded(
                  child: Text(
                    l.both
                        ? '${HijriDate.monthNamesBn[shown.month - 1]} ${shown.year} · ${HijriDate.monthNamesEn[shown.month - 1]} ${shown.year} AH'
                        : (l.mode == 'bn'
                            ? '${HijriDate.monthNamesBn[shown.month - 1]} ${shown.year} হিজরি'
                            : '${HijriDate.monthNamesEn[shown.month - 1]} ${shown.year} AH'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _shiftMonth(1)),
              ],
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7, childAspectRatio: 1.05),
              itemCount: startWeekday + days,
              itemBuilder: (_, i) {
                if (i < startWeekday) return const SizedBox.shrink();
                final d = i - startWeekday + 1;
                final isToday = shown.year == today.year &&
                    shown.month == today.month &&
                    d == today.day;
                final hasEvent = events.any(
                    (e) => e['hm'] == shown.month && e['hd'] == d);
                final greg =
                    hijriToGregorian(shown.year, shown.month, d);
                return Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isToday
                        ? Theme.of(context).colorScheme.primary
                        : null,
                    borderRadius: BorderRadius.circular(10),
                    border: hasEvent
                        ? Border.all(
                            color: Theme.of(context).colorScheme.secondary,
                            width: 1.6)
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$d',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isToday ? Colors.white : null)),
                      Text('${greg.day}/${greg.month}',
                          style: TextStyle(
                              fontSize: 10,
                              color: isToday
                                  ? Colors.white70
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant)),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              l.t('হিসাবভিত্তিক (তাবুলার) ক্যালেন্ডার — চাঁদ দেখার কারণে একদিন পার্থক্য হতে পারে। সাদা দিনগুলো (১৩, ১৪, ১৫) প্রতি মাসে রোজা রাখা সুন্নাত।',
                  'Tabular (calculated) calendar — moon sighting may differ by one day. Fasting the White Days (13, 14, 15) each month is Sunnah.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SectionTitle(l.t('গুরুত্বপূর্ণ তারিখ', 'Important dates')),
            for (final e in events)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: Text(l.t(e['bn'] as String, e['en'] as String)),
                  subtitle: Text(
                      '${e['hd']} ${HijriDate.monthNamesBn[(e['hm'] as int) - 1]} · ${e['hd']} ${HijriDate.monthNamesEn[(e['hm'] as int) - 1]}'),
                ),
              ),
            SectionTitle(l.t('তারিখ রূপান্তর', 'Date converter')),
            Wrap(
              spacing: 10,
              children: [
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.calendar_month),
                  label: Text(l.t('ইংরেজি → হিজরি', 'Gregorian → Hijri')),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(1900),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setState(() {
                        convertedGreg = picked;
                        convertedHijri = gregorianToHijri(picked);
                      });
                    }
                  },
                ),
              ],
            ),
            if (convertedHijri != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  '${convertedGreg!.day}/${convertedGreg!.month}/${convertedGreg!.year} = '
                  '${convertedHijri!.formatBn()} · ${convertedHijri!.formatEn()}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        );
      }),
    );
  }
}
