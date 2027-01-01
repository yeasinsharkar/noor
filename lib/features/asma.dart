import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class AsmaScreen extends ConsumerStatefulWidget {
  const AsmaScreen({super.key});
  @override
  ConsumerState<AsmaScreen> createState() => _State();
}

class _State extends ConsumerState<AsmaScreen> {
  String query = '';
  bool favOnly = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('আসমাউল হুসনা (৯৯ নাম)', 'Asma ul Husna (99 Names)'))),
      body: DataGate(builder: (data) {
        final items = data.asma.where((a) {
          final q = query.toLowerCase();
          final matches = q.isEmpty ||
              (a['translit'] as String).toLowerCase().contains(q) ||
              (a['en'] as String).toLowerCase().contains(q) ||
              (a['bn'] as String).contains(query) ||
              (a['bnPron'] as String).contains(query);
          final favOk = !favOnly || state.favAsma.contains(a['n']);
          return matches && favOk;
        }).toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l.t('নাম খুঁজুন', 'Search names'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onChanged: (v) => setState(() => query = v),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FilterChip(
                  label: Text(l.t('প্রিয়', 'Favorites')),
                  selected: favOnly,
                  onSelected: (v) => setState(() => favOnly = v),
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.92),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final a = items[i];
                  final fav = state.favAsma.contains(a['n']);
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Text('${a['n']}',
                                  style: const TextStyle(
                                      color: gold,
                                      fontWeight: FontWeight.bold)),
                              const Spacer(),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                    fav
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    size: 19,
                                    color: fav ? Colors.red : null),
                                onPressed: () {
                                  final next = {...state.favAsma};
                                  fav
                                      ? next.remove(a['n'] as int)
                                      : next.add(a['n'] as int);
                                  ref
                                      .read(appStateProvider.notifier)
                                      .update(state.copyWith(favAsma: next));
                                },
                              ),
                            ],
                          ),
                          Text(a['ar'] as String,
                              style: const TextStyle(
                                  fontSize: 30, color: emerald)),
                          const SizedBox(height: 4),
                          Text(
                              l.both
                                  ? '${a['bnPron']} · ${a['translit']}'
                                  : (l.mode == 'bn'
                                      ? a['bnPron'] as String
                                      : a['translit'] as String),
                              textAlign: TextAlign.center,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Expanded(
                            child: SingleChildScrollView(
                              child: BiText(l, a['bn'] as String,
                                  a['en'] as String,
                                  style: const TextStyle(fontSize: 13)),
                            ),
                          ),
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
