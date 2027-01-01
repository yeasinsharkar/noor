import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../widgets/common.dart';

class DuaScreen extends ConsumerStatefulWidget {
  const DuaScreen({super.key});
  @override
  ConsumerState<DuaScreen> createState() => _State();
}

class _State extends ConsumerState<DuaScreen> {
  String cat = 'all';

  static const cats = <(String, String, String)>[
    ('all', 'সব', 'All'),
    ('morning', 'সকাল', 'Morning'),
    ('evening', 'সন্ধ্যা', 'Evening'),
    ('sleeping', 'ঘুম', 'Sleeping'),
    ('waking', 'জাগা', 'Waking'),
    ('eating', 'খাওয়া', 'Eating'),
    ('home', 'বাসা', 'Home'),
    ('mosque', 'মসজিদ', 'Mosque'),
    ('travel', 'সফর', 'Travel'),
    ('illness', 'অসুস্থতা', 'Illness'),
    ('anxiety', 'দুশ্চিন্তা', 'Anxiety'),
    ('forgiveness', 'ক্ষমা', 'Forgiveness'),
    ('clothing', 'পোশাক', 'Clothing'),
    ('quranic', 'কুরআনিক', 'Quranic'),
    ('fasting', 'রোজা', 'Fasting'),
    ('parents', 'পিতা-মাতা/পরিবার', 'Parents/Family'),
    ('gratitude', 'কৃতজ্ঞতা', 'Gratitude'),
    ('difficulty', 'বিপদ-সংকট', 'Difficulty'),
    ('daily', 'দৈনন্দিন', 'Daily life'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('দোয়া ও আযকার', 'Dua & Azkar'))),
      body: DataGate(builder: (data) {
        final duas = data
            .listOf('duas')
            .where((d) => cat == 'all' || d['cat'] == cat)
            .toList();
        return Column(
          children: [
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(10),
                children: [
                  for (final c in cats) ...[
                    ChoiceChip(
                      label: Text(l.t(c.$2, c.$3)),
                      selected: cat == c.$1,
                      onSelected: (_) => setState(() => cat = c.$1),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: duas.length,
                itemBuilder: (_, i) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        l.t(duas[i]['titleBn'] as String,
                            duas[i]['titleEn'] as String),
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DuaCard(
                        l: l,
                        data: data,
                        item: duas[i],
                        arabicFont: state.arabicFont - 2),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
