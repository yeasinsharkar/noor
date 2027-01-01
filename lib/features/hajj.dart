import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Hajj & Umrah: step-by-step guide (ihram → farewell tawaf) plus
/// persisted preparation/travel checklists. Educational summary —
/// pilgrims should also follow their group/scholar guidance.
class HajjScreen extends ConsumerWidget {
  const HajjScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('হজ ও উমরা', 'Hajj & Umrah'))),
      body: DataGate(builder: (data) {
        final steps = data.listOf('hajj');
        final checklist = data.listOf('hajjChecklist');
        final done = state.hajjChecklistDone;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            BiText(
                l,
                'ধাপে ধাপে হজ ও উমরার গাইড। এটি শিক্ষামূলক সারসংক্ষেপ — সফরে নিজের কাফেলা/আলেমের নির্দেশনা অনুসরণ করুন। মাযহাবভেদে মতভেদ থাকলে তা উল্লেখ করা হয়েছে।',
                'Step-by-step Hajj and Umrah guide. This is an educational summary — on the journey follow your group/scholar guidance. Where schools differ, it is noted.'),
            SectionTitle(l.t('ধাপসমূহ', 'Steps')),
            for (var i = 0; i < steps.length; i++)
              Card(
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: emerald.withValues(alpha: 0.12),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: emerald, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(
                      l.t(steps[i]['titleBn'] as String,
                          steps[i]['titleEn'] as String),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(l.t(steps[i]['whenBn'] as String,
                      steps[i]['whenEn'] as String)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BiText(l, steps[i]['bodyBn'] as String,
                          steps[i]['bodyEn'] as String),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('📚 ${steps[i]['ref']}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
            SectionTitle(
                '${l.t('প্রস্তুতি ও সফরের চেকলিস্ট', 'Preparation & travel checklist')} (${done.length}/${checklist.length})'),
            LinearProgressIndicator(
              value: checklist.isEmpty ? 0 : done.length / checklist.length,
              minHeight: 8,
            ),
            const SizedBox(height: 10),
            for (final item in checklist)
              Card(
                child: CheckboxListTile(
                  title: Text(l.t(item['bn'] as String, item['en'] as String)),
                  subtitle: Text(l.t(item['groupBn'] as String,
                      item['groupEn'] as String)),
                  value: done.contains(item['id']),
                  activeColor: emerald,
                  onChanged: (v) {
                    final next = {...done};
                    if (v == true) {
                      next.add(item['id'] as String);
                    } else {
                      next.remove(item['id']);
                    }
                    ref
                        .read(appStateProvider.notifier)
                        .update(state.copyWith(hajjChecklistDone: next));
                  },
                ),
              ),
          ],
        );
      }),
    );
  }
}
