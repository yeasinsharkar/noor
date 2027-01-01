import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/search.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _State();
}

class _State extends ConsumerState<SearchScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final l = langOf(ref);
    final kindLabels = <SearchKind, (IconData, String, String)>{
      SearchKind.quran: (Icons.menu_book, 'কুরআন', 'Quran'),
      SearchKind.hadith: (Icons.format_quote, 'হাদীস', 'Hadith'),
      SearchKind.dua: (Icons.volunteer_activism, 'দোয়া', 'Dua'),
      SearchKind.asma: (Icons.star_outline, 'আসমাউল হুসনা', '99 Names'),
      SearchKind.knowledge: (Icons.auto_stories_outlined, 'জ্ঞান', 'Knowledge'),
      SearchKind.story: (Icons.book_outlined, 'গল্প', 'Stories'),
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.t('সার্বজনীন অনুসন্ধান', 'Global Search'))),
      body: DataGate(builder: (data) {
        final results = globalSearch(data, query);
        final total = totalHits(results);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l.t(
                      'কুরআন, হাদীস, দোয়া, নাম… বাংলা/English/عربي',
                      'Quran, hadith, dua, names… BN/EN/Arabic'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            Expanded(
              child: query.trim().length < 2
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: BiText(
                          l,
                          'অফলাইনে সংরক্ষিত সব কন্টেন্টে খুঁজুন — কুরআনের আয়াত (আরবি/বাংলা/ইংরেজি), হাদীস, দোয়া, আল্লাহর ৯৯ নাম, জ্ঞান ও গল্প। অন্তত ২টি অক্ষর লিখুন।',
                          'Search all bundled offline content — Quran ayahs (Arabic/BN/EN), hadith, duas, the 99 Names, knowledge and stories. Type at least 2 characters.'),
                    )
                  : total == 0
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: BiText(
                              l,
                              'কিছু পাওয়া যায়নি। অন্য শব্দ দিয়ে চেষ্টা করুন।',
                              'Nothing found. Try another word.'),
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                          children: [
                            Text(
                                '${l.t('ফলাফল', 'Results')}: $total',
                                style: Theme.of(context).textTheme.bodySmall),
                            for (final kind in SearchKind.values)
                              if (results[kind]!.isNotEmpty) ...[
                                SectionTitle(
                                    '${l.t(kindLabels[kind]!.$2, kindLabels[kind]!.$3)} (${results[kind]!.length})'),
                                for (final hit in results[kind]!)
                                  Card(
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor:
                                            emerald.withValues(alpha: 0.12),
                                        child: Icon(kindLabels[kind]!.$1,
                                            color: emerald, size: 20),
                                      ),
                                      title: Text(
                                          l.t(hit.titleBn, hit.titleEn),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          BiText(l, hit.snippetBn,
                                              hit.snippetEn,
                                              style: const TextStyle(
                                                  fontSize: 13)),
                                          if (hit.ref.isNotEmpty)
                                            Text('📚 ${hit.ref}',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall),
                                        ],
                                      ),
                                      trailing: const Icon(
                                          Icons.arrow_forward_ios,
                                          size: 15),
                                      onTap: () => context.push(hit.route),
                                    ),
                                  ),
                              ],
                          ],
                        ),
            ),
          ],
        );
      }),
    );
  }
}
