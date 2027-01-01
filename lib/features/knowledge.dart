import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../widgets/common.dart';

class KnowledgeScreen extends ConsumerWidget {
  const KnowledgeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = langOf(ref);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('ইসলামিক জ্ঞান', 'Islamic Knowledge'))),
      body: DataGate(builder: (data) {
        final items = data.listOf('knowledge');
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            for (final k in items)
              Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.auto_stories_outlined),
                  title: Text(l.t(k['titleBn'] as String, k['titleEn'] as String),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: BiText(
                          l, k['bodyBn'] as String, k['bodyEn'] as String),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('📚 ${k['ref']}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Text(
              l.t('আরও বিস্তারিত কোর্স (আরবি, তাজউইদ, সীরাত, ইতিহাস) পরবর্তী ধাপে — রোডম্যাপ দেখুন।',
                  'Deeper courses (Arabic, Tajweed, Seerah, history) come in later phases — see Roadmap.'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      }),
    );
  }
}
