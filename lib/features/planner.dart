import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/planner.dart';
import '../core/prayer_calc.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Smart planner (prayer-based day blocks) + Good Deeds / Gratitude
/// journals + gentle weekly report. All persisted locally, exportable.
class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final now = DateTime.now();
    final today = dateKey(now);
    final times = computePrayerTimes(
      date: now,
      lat: state.lat,
      lng: state.lng,
      tzOffsetHours: state.tzOffset,
      method: methodById(state.methodId),
      asrFactor: state.madhab == 'hanafi' ? 2 : 1,
      adjustments: state.adjustments,
    );
    final blockTimes = {
      'fajr': times.fajr,
      'dhuhr': times.dhuhr,
      'asr': times.asr,
      'maghrib': times.maghrib,
      'isha': times.isha,
    };
    final tasks = state.plannerTasks.where((t) => t['date'] == today).toList();
    final report = weeklyReport(state.tracker, last7DateKeys(now));

    void save(List<Map<String, dynamic>> next) => ref
        .read(appStateProvider.notifier)
        .update(state.copyWith(plannerTasks: next));

    return Scaffold(
      appBar: AppBar(
          title: Text(l.t('দৈনিক পরিকল্পনা ও জার্নাল', 'Daily Planner & Journals'))),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          BiText(
              l,
              'পাঁচ ওয়াক্ত সালাতকে কেন্দ্র করে দিন সাজান। ছোট ছোট কাজ যোগ করুন, সম্পন্ন হলে টিক দিন।',
              'Plan your day around the five prayers. Add small tasks and tick them off.'),
          for (final block in plannerBlocks) ...[
            SectionTitle(
                '${l.t(block.$2, block.$3)} · ${fmtTime(blockTimes[block.$1]!)}'),
            for (final t in tasks.where((t) => t['block'] == block.$1))
              Card(
                child: CheckboxListTile(
                  value: t['done'] == true,
                  title: Text(t['title'] as String,
                      style: TextStyle(
                          decoration: t['done'] == true
                              ? TextDecoration.lineThrough
                              : null)),
                  secondary: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => save(state.plannerTasks
                        .where((x) => x['id'] != t['id'])
                        .toList()),
                  ),
                  onChanged: (v) => save([
                    for (final x in state.plannerTasks)
                      if (x['id'] == t['id']) {...x, 'done': v == true} else x,
                  ]),
                ),
              ),
            OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(l.t('কাজ যোগ করুন', 'Add task')),
              onPressed: () => _addTask(context, l, (title) {
                save([...state.plannerTasks, makeTask(today, block.$1, title)]);
              }),
            ),
          ],
          SectionTitle(l.t('সাপ্তাহিক প্রতিবেদন', 'Weekly report')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      '${l.t('সালাত', 'Prayers')}: ${report.prayersDone}/${report.daysTracked * 5} (${(report.prayerPercent * 100).round()}%) · '
                      '${l.t('কুরআন পৃষ্ঠা', 'Quran pages')}: ${report.quranPages} · '
                      '${l.t('রোজা', 'Fasting days')}: ${report.fastingDays}'),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                      value: report.prayerPercent, minHeight: 8),
                  const SizedBox(height: 8),
                  BiText(
                      l,
                      'এটি শুধু নিজের অগ্রগতি দেখার জন্য — ঈমানের পরিমাপ নয়। অল্প হলেও নিয়মিত আমল প্রিয়।',
                      'This is only to see your own progress — not a measure of faith. Small consistent deeds are beloved.'),
                ],
              ),
            ),
          ),
          const _JournalSection(kind: 'deeds', bn: 'ভালো কাজের জার্নাল', en: 'Good Deeds Journal'),
          const _JournalSection(kind: 'gratitude', bn: 'কৃতজ্ঞতা জার্নাল', en: 'Gratitude Journal'),
        ],
      ),
    );
  }

  Future<void> _addTask(
      BuildContext context, L l, void Function(String) onAdd) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l.t('নতুন কাজ', 'New task')),
        content: TextField(
            controller: c,
            autofocus: true,
            decoration: InputDecoration(
                hintText: l.t('যেমন: ১ পৃষ্ঠা কুরআন', 'e.g. Read 1 page of Quran'))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.t('বাতিল', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.t('যোগ করুন', 'Add'))),
        ],
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) onAdd(c.text.trim());
  }
}

class _JournalSection extends ConsumerWidget {
  final String kind, bn, en;
  const _JournalSection({required this.kind, required this.bn, required this.en});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final entries = state.journalEntries
        .where((e) => e['kind'] == kind)
        .toList()
        .reversed
        .take(14)
        .toList();
    final c = TextEditingController();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.t(bn, en)),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: c,
                decoration: InputDecoration(
                  hintText: kind == 'deeds'
                      ? l.t('আজকের একটি ভালো কাজ লিখুন…', 'Write one good deed today…')
                      : l.t('আজ কিসের জন্য কৃতজ্ঞ?…', 'What are you grateful for today?…'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () {
                if (c.text.trim().isEmpty) return;
                ref.read(appStateProvider.notifier).update(state.copyWith(
                    journalEntries: [
                      ...state.journalEntries,
                      makeJournal(dateKey(DateTime.now()), kind, c.text.trim()),
                    ]));
              },
              child: Text(l.t('সংরক্ষণ', 'Save')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Text(l.t('এখনো কোনো লেখা নেই।', 'No entries yet.'),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        for (final e in entries)
          Card(
            child: ListTile(
              leading: Icon(
                  kind == 'deeds' ? Icons.volunteer_activism : Icons.favorite,
                  color: emerald),
              title: Text(e['text'] as String),
              subtitle: Text(e['date'] as String),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => ref
                    .read(appStateProvider.notifier)
                    .update(state.copyWith(
                        journalEntries: state.journalEntries
                            .where((x) => x['id'] != e['id'])
                            .toList())),
              ),
            ),
          ),
      ],
    );
  }
}
