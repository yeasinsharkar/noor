import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class DhikrScreen extends ConsumerStatefulWidget {
  const DhikrScreen({super.key});
  @override
  ConsumerState<DhikrScreen> createState() => _State();
}

class _State extends ConsumerState<DhikrScreen> {
  String selectedId = 'subhanallah';
  int target = 33;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final todayKey = dateKey(DateTime.now());
    final counts =
        state.dhikrDate == todayKey ? state.dhikrToday : const <String, int>{};
    final count = counts[selectedId] ?? 0;
    final totalToday = counts.values.fold(0, (a, b) => a + b);

    void setCount(int v) {
      final next = {...counts, selectedId: v < 0 ? 0 : v};
      ref.read(appStateProvider.notifier).update(
          state.copyWith(dhikrToday: next, dhikrDate: todayKey));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.t('যিকির ও তাসবীহ', 'Dhikr & Tasbih'))),
      body: DataGate(builder: (data) {
        final items = data.listOf('dhikr');
        final custom = state.customDhikr
            .map((c) => <String, dynamic>{
                  'id': 'custom:$c',
                  'ar': c,
                  'pron': '',
                  'translit': c,
                  'bn': 'নিজের যিকির',
                  'en': 'Custom dhikr',
                  'ref': '—',
                })
            .toList();
        final all = [...items, ...custom];
        final selected = all.firstWhere((e) => e['id'] == selectedId,
            orElse: () => all.first);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
                '${l.t('আজকের মোট যিকির', "Today's total dhikr")}: $totalToday',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in all)
                  ChoiceChip(
                    label: Text(l.both
                        ? '${d['pron'].toString().isEmpty ? d['translit'] : d['pron']} · ${d['translit']}'
                        : (l.mode == 'bn'
                            ? (d['pron'].toString().isEmpty
                                ? d['translit'].toString()
                                : d['pron'].toString())
                            : d['translit'].toString())),
                    selected: selectedId == d['id'],
                    onSelected: (_) =>
                        setState(() => selectedId = d['id'] as String),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 17),
                  label: Text(l.t('নিজের যিকির', 'Custom')),
                  onPressed: () => _addCustom(context, state, l),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    ArabicText(selected['ar'] as String,
                        fontSize: state.arabicFont + 4),
                    const SizedBox(height: 8),
                    BiText(l, selected['bn'] as String,
                        selected['en'] as String),
                    const SizedBox(height: 6),
                    Text('📚 ${selected['ref']}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (count + 1 == target) HapticFeedback.heavyImpact();
                  setCount(count + 1);
                },
                child: Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: emerald,
                    boxShadow: [
                      BoxShadow(
                          color: emerald.withValues(alpha: 0.4),
                          blurRadius: 22,
                          offset: const Offset(0, 8))
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$count',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 52,
                                fontWeight: FontWeight.bold)),
                        Text('/ $target',
                            style: const TextStyle(color: Colors.white70)),
                        Text(l.t('ট্যাপ করুন', 'Tap'),
                            style: const TextStyle(color: gold)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
                value: target == 0 ? 0 : (count / target).clamp(0, 1),
                minHeight: 8),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final t in [33, 100, 500, 1000])
                  ChoiceChip(
                    label: Text('${l.t('লক্ষ্য', 'Target')} $t'),
                    selected: target == t,
                    onSelected: (_) => setState(() => target = t),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.restart_alt),
                  label: Text(l.t('রিসেট', 'Reset')),
                  onPressed: () => setCount(0),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.remove),
                  label: Text(l.t('এক কম', 'Minus one')),
                  onPressed: () => setCount(count - 1),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l.t('নামাযের পর ৩৩ বার করে সুবহানাল্লাহ, আলহামদুলিল্লাহ, আল্লাহু আকবার পড়া সহীহ মুসলিম ৫৯৫-এ বর্ণিত। অন্য লক্ষ্যগুলো আপনার ব্যক্তিগত — কোনো নির্দিষ্ট সওয়াবের দাবি করা হয়নি।',
                  'Post-prayer 33x SubhanAllah, Alhamdulillah, Allahu Akbar is in Sahih Muslim 595. Other targets are personal — no specific reward is claimed.'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _addCustom(
      BuildContext context, AppState state, L l) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l.t('নিজের যিকির যোগ করুন', 'Add custom dhikr')),
        content: TextField(
            controller: c,
            decoration:
                InputDecoration(hintText: l.t('যিকির লিখুন', 'Write dhikr'))),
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
    if (ok == true && c.text.trim().isNotEmpty) {
      ref.read(appStateProvider.notifier).update(
          state.copyWith(customDhikr: [...state.customDhikr, c.text.trim()]));
      setState(() => selectedId = 'custom:${c.text.trim()}');
    }
  }
}
