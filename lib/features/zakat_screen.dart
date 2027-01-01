import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/zakat.dart';
import '../widgets/common.dart';

class ZakatScreen extends ConsumerStatefulWidget {
  const ZakatScreen({super.key});
  @override
  ConsumerState<ZakatScreen> createState() => _State();
}

class _State extends ConsumerState<ZakatScreen> {
  final cash = TextEditingController();
  final goldG = TextEditingController();
  final goldPrice = TextEditingController();
  final silverG = TextEditingController();
  final silverPrice = TextEditingController();
  final business = TextEditingController();
  final debts = TextEditingController();
  bool useSilverNisab = false;
  ZakatResult? result;

  double _v(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final l = langOf(ref);
    Widget field(TextEditingController c, String bn, String en) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: TextField(
            controller: c,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.t(bn, en),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.t('যাকাত ক্যালকুলেটর', 'Zakat Calculator'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BiText(
              l,
              'নিসাব: ৮৭.৪৮ গ্রাম সোনা অথবা ৬১২.৩৬ গ্রাম রুপার মূল্য। যাকাতের হার ২.৫%। আজকের বাজারদর নিজে বসান — অ্যাপ কোনো দর দাবি করে না।',
              'Nisab: value of 87.48 g gold or 612.36 g silver. Zakat rate 2.5%. Enter today\'s market prices yourself — the app claims no prices.'),
          const SizedBox(height: 8),
          field(cash, 'নগদ অর্থ ও ব্যাংক ব্যালান্স', 'Cash and bank balance'),
          field(goldG, 'সোনা (গ্রাম)', 'Gold (grams)'),
          field(goldPrice, 'সোনার দর (প্রতি গ্রাম)', 'Gold price (per gram)'),
          field(silverG, 'রুপা (গ্রাম)', 'Silver (grams)'),
          field(silverPrice, 'রুপার দর (প্রতি গ্রাম)', 'Silver price (per gram)'),
          field(business, 'ব্যবসায়িক সম্পদ', 'Business assets'),
          field(debts, 'ঋণ/দেনা (বাদ যাবে)', 'Debts (deducted)'),
          SwitchListTile(
            title: Text(l.t('রুপার নিসাব ব্যবহার করুন', 'Use silver nisab')),
            subtitle: Text(l.t('বন্ধ থাকলে সোনার নিসাব', 'Off = gold nisab')),
            value: useSilverNisab,
            onChanged: (v) => setState(() => useSilverNisab = v),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: emerald,
                minimumSize: const Size.fromHeight(50)),
            onPressed: () => setState(() {
              result = calculateZakat(
                cash: _v(cash),
                goldGrams: _v(goldG),
                goldPricePerGram: _v(goldPrice),
                silverGrams: _v(silverG),
                silverPricePerGram: _v(silverPrice),
                businessAssets: _v(business),
                debts: _v(debts),
                useSilverNisab: useSilverNisab,
              );
            }),
            child: Text(l.t('হিসাব করুন', 'Calculate')),
          ),
          if (result != null) ...[
            const SizedBox(height: 16),
            Card(
              color: emerald.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${l.t('মোট সম্পদ', 'Total assets')}: ${result!.totalAssets.toStringAsFixed(2)}'),
                    Text(
                        '${l.t('ঋণ বাদে নিট সম্পদ', 'Net wealth after debts')}: ${result!.netWealth.toStringAsFixed(2)}'),
                    Text(
                        '${l.t('নিসাব', 'Nisab')}: ${result!.nisab.toStringAsFixed(2)}'),
                    const Divider(),
                    Text(
                      result!.liable
                          ? '${l.t('প্রদেয় যাকাত (২.৫%)', 'Zakat due (2.5%)')}: ${result!.zakatDue.toStringAsFixed(2)}'
                          : l.t('নিসাব পূর্ণ হয়নি — এই হিসাব অনুযায়ী যাকাত ফরজ নয়।',
                              'Below nisab — zakat is not obligatory by this calculation.'),
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            l.t('দ্রষ্টব্য: এটি একটি হিসাব সহায়ক, ফতোয়া নয়। সম্পদের ধরন ও বছর পূর্ণ হওয়ার শর্তে সন্দেহ থাকলে যোগ্য আলেমের পরামর্শ নিন। যাকাতের খাত: কুরআন ৯:৬০।',
                'Note: this is a calculation aid, not a fatwa. For asset types and the one-year condition, consult a qualified scholar. Zakat recipients: Quran 9:60.'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
