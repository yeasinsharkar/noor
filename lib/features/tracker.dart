import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class TrackerScreen extends ConsumerWidget {
  const TrackerScreen({super.key});

  static const prayerNames = [
    ('ফজর', 'Fajr'),
    ('যোহর', 'Dhuhr'),
    ('আসর', 'Asr'),
    ('মাগরিব', 'Maghrib'),
    ('ইশা', 'Isha'),
  ];
  static const amalItems = [
    ('quran', 'কুরআন তিলাওয়াত', 'Read Quran'),
    ('azkar', 'সকাল-সন্ধ্যার আযকার', 'Morning/evening azkar'),
    ('sadaqah', 'সদকা/ভালো কাজ', 'Sadaqah / good deed'),
    ('parents', 'বাবা-মায়ের খোঁজ/সেবা', 'Care for parents'),
    ('gratitude', 'কৃতজ্ঞতা প্রকাশ', 'Gratitude'),
  ];

  Map<String, dynamic> _record(AppState s, String key) {
    final r = s.tracker[key];
    if (r is Map) return r.cast<String, dynamic>();
    return {
      'prayers': [false, false, false, false, false],
      'quranPages': 0,
      'fasting': false,
      'amal': <String, dynamic>{},
    };
  }

  void _save(WidgetRef ref, AppState s, String key, Map<String, dynamic> rec) {
    final next = {...s.tracker, key: rec};
    ref.read(appStateProvider.notifier).update(s.copyWith(tracker: next));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final now = DateTime.now();
    final key = dateKey(now);
    final rec = _record(state, key);
    final prayers = ((rec['prayers'] as List?) ?? [false, false, false, false, false])
        .map((e) => e == true)
        .toList();
    while (prayers.length < 5) {
      prayers.add(false);
    }
    final amal = ((rec['amal'] as Map?) ?? {}).cast<String, dynamic>();

    return Scaffold(
      appBar: AppBar(title: Text(l.t('ইবাদত ট্র্যাকার', 'Worship Tracker'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BiText(
              l,
              'এটি আপনার ব্যক্তিগত হিসাব — কারো ঈমানের মাপকাঠি নয়, প্রতিযোগিতাও নয়। ছোট ছোট ধারাবাহিক আমলই প্রিয়।',
              'This is your personal record — not a measure of anyone\'s faith, and not a competition. Small consistent deeds are beloved.'),
          SectionTitle(l.t('আজকের সালাত', "Today's prayers")),
          for (var i = 0; i < 5; i++)
            Card(
              child: CheckboxListTile(
                title: Text(l.t(prayerNames[i].$1, prayerNames[i].$2)),
                value: prayers[i],
                activeColor: emerald,
                onChanged: (v) {
                  final next = [...prayers];
                  next[i] = v ?? false;
                  _save(ref, state, key, {...rec, 'prayers': next});
                },
              ),
            ),
          SectionTitle(l.t('কুরআন ও রোজা', 'Quran and fasting')),
          Card(
            child: ListTile(
              title: Text(l.t('আজ পড়া পৃষ্ঠা', 'Pages read today')),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () {
                      final p = ((rec['quranPages'] as num?) ?? 0).toInt();
                      _save(ref, state, key,
                          {...rec, 'quranPages': p > 0 ? p - 1 : 0});
                    },
                  ),
                  Text('${rec['quranPages'] ?? 0}',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: () {
                      final p = ((rec['quranPages'] as num?) ?? 0).toInt();
                      _save(ref, state, key, {...rec, 'quranPages': p + 1});
                    },
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: SwitchListTile(
              title: Text(l.t('আজ রোজা রেখেছি', 'Fasting today')),
              value: rec['fasting'] == true,
              activeThumbColor: emerald,
              onChanged: (v) =>
                  _save(ref, state, key, {...rec, 'fasting': v}),
            ),
          ),
          SectionTitle(l.t('দৈনিক আমল', 'Daily amal checklist')),
          for (final item in amalItems)
            Card(
              child: CheckboxListTile(
                title: Text(l.t(item.$2, item.$3)),
                value: amal[item.$1] == true,
                activeColor: emerald,
                onChanged: (v) {
                  final nextAmal = {...amal, item.$1: v ?? false};
                  _save(ref, state, key, {...rec, 'amal': nextAmal});
                },
              ),
            ),
          SectionTitle(l.t('গত ৭ দিন', 'Last 7 days')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  for (var d = 6; d >= 0; d--)
                    Builder(builder: (_) {
                      final date = now.subtract(Duration(days: d));
                      final r = _record(state, dateKey(date));
                      final p = ((r['prayers'] as List?) ?? [])
                          .where((e) => e == true)
                          .length;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(
                                width: 86,
                                child: Text(
                                    '${date.day}/${date.month}/${date.year}')),
                            Expanded(
                                child: LinearProgressIndicator(
                                    value: p / 5, minHeight: 7)),
                            const SizedBox(width: 10),
                            Text('$p/5'),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
