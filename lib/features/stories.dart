import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Story Mode: prophets, sahabah and children's stories from verified
/// Quran/Hadith accounts only, each with references and an authenticity
/// note. Reading progress is persisted (storiesRead).
class StoriesScreen extends ConsumerStatefulWidget {
  const StoriesScreen({super.key});
  @override
  ConsumerState<StoriesScreen> createState() => _State();
}

class _State extends ConsumerState<StoriesScreen> {
  String cat = 'all';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final cats = <(String, String, String)>[
      ('all', 'সব', 'All'),
      ('prophets', 'নবীদের গল্প', "Prophets' stories"),
      ('sahabah', 'সাহাবীদের গল্প', 'Sahabah stories'),
      ('children', 'শিশুদের গল্প', "Children's stories"),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.t('গল্পের জগৎ', 'Story Mode'))),
      body: DataGate(builder: (data) {
        final all = data.listOf('stories');
        final items =
            all.where((s) => cat == 'all' || s['cat'] == cat).toList();
        final readCount =
            all.where((s) => state.storiesRead.contains(s['id'])).length;
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            BiText(
                l,
                'কুরআন ও সহীহ হাদীসে বর্ণিত যাচাইকৃত গল্প — প্রতিটিতে রেফারেন্স ও সত্যতা-নোট আছে। বিতর্কিত/দুর্বল বর্ণনা এখানে নেই।',
                'Verified stories from the Quran and authentic hadith — each with references and an authenticity note. Disputed/weak narrations are not included.'),
            const SizedBox(height: 10),
            LinearProgressIndicator(
                value: all.isEmpty ? 0 : readCount / all.length,
                minHeight: 8),
            const SizedBox(height: 6),
            Text(
                '${l.t('পড়া হয়েছে', 'Read')}: $readCount/${all.length}',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final c in cats)
                  ChoiceChip(
                    label: Text(l.t(c.$2, c.$3)),
                    selected: cat == c.$1,
                    onSelected: (_) => setState(() => cat = c.$1),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            for (final s in items)
              Card(
                child: ExpansionTile(
                  leading: Icon(
                    state.storiesRead.contains(s['id'])
                        ? Icons.check_circle
                        : Icons.book_outlined,
                    color: emerald,
                  ),
                  title: Text(
                      l.t(s['titleBn'] as String, s['titleEn'] as String),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('📚 ${s['ref']}',
                      style: Theme.of(context).textTheme.bodySmall),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  onExpansionChanged: (open) {
                    if (open && !state.storiesRead.contains(s['id'])) {
                      ref.read(appStateProvider.notifier).update(
                          state.copyWith(
                              storiesRead: {...state.storiesRead, s['id'] as String}));
                    }
                  },
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BiText(
                          l, s['bodyBn'] as String, s['bodyEn'] as String),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BiText(
                        l,
                        '✅ সত্যতা: ${s['authenticityBn']}',
                        '✅ Authenticity: ${s['authenticityEn']}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.quiz_outlined),
              label: Text(l.t('গল্পের কুইজ খেলুন (নবী/ইতিহাস)',
                  'Play the story quiz (Prophets/History)')),
              onPressed: () => context.push('/quiz'),
            ),
          ],
        );
      }),
    );
  }
}
