import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class SalahAcademyScreen extends ConsumerWidget {
  const SalahAcademyScreen({super.key});

  String _typeLabel(L l, String type) => switch (type) {
        'fard' => l.t('ফরজ/রুকন', 'Fard/Pillar'),
        'wajib' => l.t('ওয়াজিব', 'Wajib'),
        _ => l.t('সুন্নাত', 'Sunnah'),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('সালাত ও আমল একাডেমি', 'Salah Academy'))),
      body: DataGate(builder: (data) {
        final lessons = data.listOf('salah');
        final done = lessons
            .where((e) => state.salahDone.contains(e['id']))
            .length;
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            BiText(
                l,
                'ধাপে ধাপে সালাত শিখুন। ফরজ, ওয়াজিব ও সুন্নাত আলাদা করে চিহ্নিত। মাযহাবগত মতভেদ থাকলে তা উল্লেখ করা হয়েছে — নিজের মাযহাব/আলেম অনুসরণ করুন।',
                'Learn Salah step by step. Fard, wajib and sunnah are marked separately. Madhab differences are noted where relevant — follow your school/scholar.'),
            const SizedBox(height: 10),
            LinearProgressIndicator(
                value: lessons.isEmpty ? 0 : done / lessons.length,
                minHeight: 8),
            Text('$done/${lessons.length} ${l.t('সম্পন্ন', 'completed')}'),
            const SizedBox(height: 8),
            for (var i = 0; i < lessons.length; i++)
              Card(
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: state.salahDone.contains(lessons[i]['id'])
                        ? emerald
                        : emerald.withValues(alpha: 0.12),
                    child: Icon(
                      state.salahDone.contains(lessons[i]['id'])
                          ? Icons.check
                          : Icons.school_outlined,
                      color: state.salahDone.contains(lessons[i]['id'])
                          ? Colors.white
                          : emerald,
                      size: 19,
                    ),
                  ),
                  title: Text(
                      '${i + 1}. ${l.t(lessons[i]['titleBn'] as String, lessons[i]['titleEn'] as String)}'),
                  subtitle:
                      Chip(label: Text(_typeLabel(l, lessons[i]['type'] as String))),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BiText(l, lessons[i]['bodyBn'] as String? ?? '',
                          lessons[i]['bodyEn'] as String? ?? ''),
                    ),
                    if ((lessons[i]['ar'] as String?)?.isNotEmpty == true ||
                        lessons[i]['quranRef'] != null)
                      DuaCard(
                          l: l,
                          data: data,
                          item: lessons[i],
                          arabicFont: state.arabicFont - 2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('📚 ${lessons[i]['ref']}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonalIcon(
                        icon: Icon(state.salahDone.contains(lessons[i]['id'])
                            ? Icons.check_circle
                            : Icons.check_circle_outline),
                        label: Text(state.salahDone.contains(lessons[i]['id'])
                            ? l.t('শেখা হয়েছে', 'Learned')
                            : l.t('শেখা হয়েছে চিহ্নিত করুন', 'Mark as learned')),
                        onPressed: () {
                          final next = {...state.salahDone};
                          final id = lessons[i]['id'] as String;
                          next.contains(id) ? next.remove(id) : next.add(id);
                          ref
                              .read(appStateProvider.notifier)
                              .update(state.copyWith(salahDone: next));
                        },
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.quiz_outlined),
              label: Text(l.t('জ্ঞান যাচাই: কুইজ', 'Check knowledge: Quiz')),
              onPressed: () => context.push('/quiz'),
            ),
          ],
        );
      }),
    );
  }
}
