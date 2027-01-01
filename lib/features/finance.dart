import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/planner.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Sadaqah & charity tracker + Qurbani planner + inheritance education.
/// Education only for inheritance — no fatwa calculator.
class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  static const qurbaniItems = [
    ('budget', 'বাজেট ঠিক করা', 'Set a budget'),
    ('animal', 'পশু নির্বাচন (বয়স/ত্রুটি যাচাই)', 'Choose animal (check age/defects)'),
    ('share', 'শেয়ার/ভাগ নিশ্চিত করা', 'Confirm shares'),
    ('butcher', 'কসাই/ব্যবস্থাপনা ঠিক করা', 'Arrange butcher/help'),
    ('distribution', 'মাংস বণ্টন পরিকল্পনা (নিজে/আত্মীয়/গরিব)', 'Meat distribution plan (self/relatives/poor)'),
    ('dua', 'কুরবানির দোয়া ও নিয়ম পড়া', 'Read qurbani dua and rules'),
    ('eid', 'ঈদের সালাত ও তাকবীরের প্রস্তুতি', 'Eid prayer and takbeer preparation'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final records = [...state.sadaqahRecords].reversed.toList();
    final total = sadaqahTotal(state.sadaqahRecords);

    return Scaffold(
      appBar: AppBar(
          title: Text(l.t('সদকা, কুরবানি ও অর্থ', 'Sadaqah, Qurbani & Finance'))),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: emerald.withValues(alpha: 0.10),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.t('মোট সদকা (রেকর্ড অনুযায়ী)', 'Total sadaqah (recorded)'),
                      style: Theme.of(context).textTheme.titleMedium),
                  Text('৳ ${total.toStringAsFixed(total % 1 == 0 ? 0 : 2)}',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(color: emerald, fontWeight: FontWeight.bold)),
                  BiText(l,
                      'গোপন সদকা উত্তম; এই রেকর্ড শুধু আপনার ডিভাইসে থাকে।',
                      'Secret charity is best; these records stay only on your device.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            icon: const Icon(Icons.add),
            label: Text(l.t('সদকা রেকর্ড যোগ করুন', 'Add sadaqah record')),
            onPressed: () => _addRecord(context, ref, state, l),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.calculate_outlined),
            label: Text(l.t('যাকাত ক্যালকুলেটর খুলুন', 'Open Zakat calculator')),
            onPressed: () => context.push('/zakat'),
          ),
          if (records.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(l.t('এখনো কোনো রেকর্ড নেই।', 'No records yet.')),
            ),
          for (final r in records)
            Card(
              child: ListTile(
                leading: const Icon(Icons.volunteer_activism, color: emerald),
                title: Text('৳ ${(r['amount'] as num).toString()} · ${r['category']}'),
                subtitle: Text(
                    '${r['date']}${(r['note'] as String).isEmpty ? '' : ' · ${r['note']}'}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => ref
                      .read(appStateProvider.notifier)
                      .update(state.copyWith(
                          sadaqahRecords: state.sadaqahRecords
                              .where((x) => x['id'] != r['id'])
                              .toList())),
                ),
              ),
            ),
          SectionTitle(l.t('কুরবানি পরিকল্পনা', 'Qurbani planner')),
          for (final item in qurbaniItems)
            Card(
              child: CheckboxListTile(
                value: state.qurbaniDone.contains(item.$1),
                title: Text(l.t(item.$2, item.$3)),
                onChanged: (v) {
                  final next = {...state.qurbaniDone};
                  v == true ? next.add(item.$1) : next.remove(item.$1);
                  ref
                      .read(appStateProvider.notifier)
                      .update(state.copyWith(qurbaniDone: next));
                },
              ),
            ),
          BiText(
              l,
              'কুরবানির বিধান (কার উপর ওয়াজিব, পশুর বয়স, ভাগ) মাজহাবভেদে ভিন্ন হতে পারে — নিজের মাজহাব/আলেম অনুযায়ী যাচাই করুন।',
              'Qurbani rulings (who must offer, animal age, shares) can differ by school — verify with your school/scholar.'),
          SectionTitle(l.t('উত্তরাধিকার (মীরাস) শিক্ষা', 'Inheritance (Miras) education')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: BiText(
                  l,
                  'ইসলামে উত্তরাধিকারের অংশ আল্লাহ নির্ধারণ করেছেন (সূরা আন-নিসা ৪:১১–১২, ৪:১৭৬)। সাধারণ নীতি: প্রথমে মৃতের দাফন-খরচ ও ঋণ পরিশোধ, তারপর ওসিয়ত (সর্বোচ্চ এক-তৃতীয়াংশ, উত্তরাধিকারীর জন্য নয়), তারপর নির্ধারিত অংশীদারদের (স্বামী/স্ত্রী, পিতা-মাতা, সন্তান ইত্যাদি) অংশ, অবশিষ্ট আত্মীয়দের (আসাবা) মধ্যে বণ্টন। প্রতিটি পরিবারের হিসাব আলাদা — এই অ্যাপ ফতোয়া বা চূড়ান্ত হিসাব দেয় না; সম্পত্তি বণ্টনের আগে যোগ্য আলেম/আইনজীবীর সাহায্য নিন।',
                  'Inheritance shares are fixed by Allah (Surah An-Nisa 4:11–12, 4:176). General order: funeral costs and debts first, then bequest (max one-third, not to an heir), then the fixed-share heirs (spouse, parents, children, etc.), then the residue to residuary relatives (asaba). Every family case differs — this app gives no fatwa or final calculation; consult a qualified scholar/lawyer before distributing property.'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addRecord(
      BuildContext context, WidgetRef ref, AppState state, L l) async {
    final amount = TextEditingController();
    final note = TextEditingController();
    var category = 'সাধারণ · General';
    const cats = [
      'সাধারণ · General',
      'মসজিদ · Mosque',
      'গরিব/অসহায় · Poor',
      'শিক্ষা · Education',
      'চিকিৎসা · Medical',
      'খাদ্য · Food',
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(l.t('সদকা রেকর্ড', 'Sadaqah record')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: l.t('পরিমাণ (৳)', 'Amount (BDT)')),
              ),
              DropdownButtonFormField<String>(
                initialValue: category,
                items: cats
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setLocal(() => category = v ?? category),
              ),
              TextField(
                controller: note,
                decoration:
                    InputDecoration(labelText: l.t('নোট (ঐচ্ছিক)', 'Note (optional)')),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.t('বাতিল', 'Cancel'))),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l.t('সংরক্ষণ', 'Save'))),
          ],
        ),
      ),
    );
    final value = double.tryParse(amount.text.trim());
    if (ok == true && value != null && value > 0) {
      ref.read(appStateProvider.notifier).update(state.copyWith(
          sadaqahRecords: [
            ...state.sadaqahRecords,
            makeSadaqah(
                dateKey(DateTime.now()), value, category, note.text.trim()),
          ]));
    }
  }
}
