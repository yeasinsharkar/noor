import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/hijri.dart';
import '../core/l10n.dart';
import '../core/prayer_calc.dart';
import '../core/ramadan.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Ramadan & Fasting: countdown, suhoor/iftar from the offline prayer
/// calculation, fasting tracker (shared with Worship Tracker), iftar
/// dua and educational articles. Hijri dates are tabular/calculated.
class RamadanScreen extends ConsumerWidget {
  const RamadanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final now = DateTime.now();
    final info = ramadanInfo(now);

    PrayerTimes timesFor(DateTime date) => computePrayerTimes(
          date: date,
          lat: state.lat,
          lng: state.lng,
          tzOffsetHours: state.tzOffset,
          method: methodById(state.methodId),
          asrFactor: state.madhab == 'hanafi' ? 2 : 1,
          adjustments: state.adjustments,
        );
    final today = timesFor(now);
    final key = dateKey(now);
    final rec = (state.tracker[key] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};
    final fastingToday = rec['fasting'] == true;
    final ramadanFasts =
        info.isRamadan ? fastingCountInRamadan(state.tracker, now) : 0;

    return Scaffold(
      appBar: AppBar(title: Text(l.t('রমজান ও রোজা', 'Ramadan & Fasting'))),
      body: DataGate(builder: (data) {
        final articles = data.listOf('ramadan');
        final iftarDua = data
            .listOf('duas')
            .where((d) => d['id'] == 'iftar' || d['id'] == 'laylatul-qadr')
            .toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: emerald,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('🌙 ${l.t('রমজান', 'Ramadan')} ${info.ramadanYear} ${l.t('হিজরি', 'AH')}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    if (info.isRamadan)
                      Text(
                        l.t('আজ রমজানের ${info.dayOfRamadan}তম দিন — আল্লাহ আপনার রোজা কবুল করুন।',
                            'Today is day ${info.dayOfRamadan} of Ramadan — may Allah accept your fast.'),
                        style: const TextStyle(color: Colors.white),
                      )
                    else
                      Text(
                        l.t('রমজান শুরু হতে বাকি ${info.daysUntil} দিন (আনুমানিক ${info.ramadanStart.day}/${info.ramadanStart.month}/${info.ramadanStart.year})',
                            '${info.daysUntil} days until Ramadan (approx. ${info.ramadanStart.day}/${info.ramadanStart.month}/${info.ramadanStart.year})'),
                        style: const TextStyle(color: Colors.white),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      l.t('হিজরি তারিখ হিসাবভিত্তিক; চাঁদ দেখার উপর একদিন পার্থক্য হতে পারে।',
                          'Hijri dates are calculated; moon sighting may differ by one day.'),
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle(l.t('আজকের সাহরী ও ইফতার', "Today's suhoor & iftar")),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '🌅 ${l.t('সাহরী শেষ (ফজর)', 'Suhoor ends (Fajr)')}: ${fmtTime(today.fajr)}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(
                        '🌇 ${l.t('ইফতার (মাগরিব)', 'Iftar (Maghrib)')}: ${fmtTime(today.maghrib)}',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(
                      '${l.t('অবস্থান', 'Location')}: ${state.locationName} · ${l.t('পদ্ধতি', 'Method')}: ${l.t(methodById(state.methodId).nameBn, methodById(state.methodId).nameEn)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle(l.t('রোজার ট্র্যাকার', 'Fasting tracker')),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(l.t('আজ রোজা রেখেছি', 'Fasting today')),
                    value: fastingToday,
                    activeThumbColor: emerald,
                    onChanged: (v) {
                      final nextRec = {...rec, 'fasting': v};
                      ref.read(appStateProvider.notifier).update(
                          state.copyWith(
                              tracker: {...state.tracker, key: nextRec}));
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: Text(info.isRamadan
                        ? l.t('এই রমজানে রোজা: $ramadanFastsটি',
                            'Fasts this Ramadan: $ramadanFasts')
                        : l.t('মোট রেকর্ড করা রোজা: ${totalFastingDays(state.tracker)}টি',
                            'Total recorded fasts: ${totalFastingDays(state.tracker)}')),
                    subtitle: Text(l.t(
                        'ট্র্যাকারের সাথে সংযুক্ত — একই হিসাব দুই জায়গায়।',
                        'Shared with the Worship Tracker — one record, both places.')),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => context.push('/tracker'),
                  ),
                ],
              ),
            ),
            SectionTitle(l.t('লাইলাতুল কদরের সম্ভাব্য রাতসমূহ',
                'Nights to seek Laylatul Qadr')),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final d in laylatulQadrNights(info.ramadanYear))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                            '• ${gregorianToHijri(d).day} ${l.t('রমজান', 'Ramadan')} — ${d.day}/${d.month}/${d.year}'),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      l.t('রাত শুরু হয় আগের দিন মাগরিব থেকে। তারিখ হিসাবভিত্তিক।',
                          'The night begins at Maghrib the evening before. Dates are calculated.'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle(l.t('ইফতার ও কদরের দোয়া', 'Iftar & Qadr duas')),
            for (final d in iftarDua)
              DuaCard(l: l, data: data, item: d, arabicFont: state.arabicFont - 2),
            SectionTitle(l.t('রমজান শিক্ষা', 'Ramadan education')),
            for (final a in articles)
              Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.nightlight_outlined),
                  title: Text(
                      l.t(a['titleBn'] as String, a['titleEn'] as String),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BiText(
                          l, a['bodyBn'] as String, a['bodyEn'] as String),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('📚 ${a['ref']}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }
}
