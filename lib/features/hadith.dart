import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class HadithScreen extends ConsumerStatefulWidget {
  final String initialQuery;
  const HadithScreen({super.key, this.initialQuery = ''});
  @override
  ConsumerState<HadithScreen> createState() => _State();
}

class _State extends ConsumerState<HadithScreen> {
  late String query = widget.initialQuery;
  String collection = 'all';
  bool favOnly = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('হাদীস সংকলন', 'Hadith Collection'))),
      body: DataGate(builder: (data) {
        final collections = {
          'all': l.t('সব', 'All'),
          for (final h in data.hadith)
            h['collection'] as String:
                l.t(h['collectionBn'] as String, h['collection'] as String),
        };
        final items = data.hadith.where((h) {
          final q = query.toLowerCase();
          final matches = q.isEmpty ||
              (h['en'] as String).toLowerCase().contains(q) ||
              (h['bn'] as String).contains(query) ||
              h['number'].toString() == q;
          final collOk =
              collection == 'all' || h['collection'] == collection;
          final favOk = !favOnly ||
              state.favHadith.contains('${h['collection']}:${h['number']}');
          return matches && collOk && favOk;
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: TextEditingController(text: query),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l.t('হাদীস খুঁজুন', 'Search hadith'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final e in collections.entries) ...[
                    ChoiceChip(
                      label: Text(e.value),
                      selected: collection == e.key,
                      onSelected: (_) => setState(() => collection = e.key),
                    ),
                    const SizedBox(width: 6),
                  ],
                  FilterChip(
                    label: Text(l.t('প্রিয়', 'Favorites')),
                    selected: favOnly,
                    onSelected: (v) => setState(() => favOnly = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: items.length + 1,
                itemBuilder: (_, i) {
                  if (i == items.length) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        l.t('এটি যাচাইকৃত প্রারম্ভিক সংকলন (${data.hadith.length}টি হাদীস)। পূর্ণ ছয় কিতাবের কর্পাস পরবর্তী ধাপে লাইসেন্স/যাচাইকৃত ডেটাসেটসহ আসবে — রোডম্যাপ দেখুন।',
                            'This is a verified starter collection (${data.hadith.length} hadith). The full six-book corpus comes in a later phase with a licensed/verified dataset — see Roadmap.'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    );
                  }
                  final h = items[i];
                  final key = '${h['collection']}:${h['number']}';
                  final fav = state.favHadith.contains(key);
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${l.t(h['collectionBn'] as String, h['collection'] as String)} ${h['number']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: emerald),
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                    fav ? Icons.favorite : Icons.favorite_border,
                                    color: fav ? Colors.red : null),
                                onPressed: () {
                                  final next = {...state.favHadith};
                                  fav ? next.remove(key) : next.add(key);
                                  ref
                                      .read(appStateProvider.notifier)
                                      .update(state.copyWith(favHadith: next));
                                },
                              ),
                            ],
                          ),
                          Text('${h['section']} · ${h['grade']}',
                              style: Theme.of(context).textTheme.bodySmall),
                          if ((h['ar'] as String).isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ArabicText(h['ar'] as String,
                                fontSize: state.arabicFont - 4),
                          ],
                          const SizedBox(height: 10),
                          BiText(
                              l,
                              (h['bn'] as String).isEmpty
                                  ? h['en'] as String
                                  : h['bn'] as String,
                              h['en'] as String),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}
