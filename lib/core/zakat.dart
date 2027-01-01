/// Zakat calculation. Nisab thresholds: 87.48 g gold / 612.36 g silver
/// (commonly used values). Rate 2.5% on qualifying wealth held a lunar
/// year. This is a calculator, not a fatwa — UI shows a disclaimer.
class ZakatResult {
  final double totalAssets;
  final double netWealth;
  final double nisab;
  final bool liable;
  final double zakatDue;
  const ZakatResult(
      this.totalAssets, this.netWealth, this.nisab, this.liable, this.zakatDue);
}

ZakatResult calculateZakat({
  required double cash,
  required double goldGrams,
  required double goldPricePerGram,
  required double silverGrams,
  required double silverPricePerGram,
  required double businessAssets,
  required double debts,
  required bool useSilverNisab,
}) {
  final assets = cash +
      goldGrams * goldPricePerGram +
      silverGrams * silverPricePerGram +
      businessAssets;
  final net = assets - debts;
  final nisab = useSilverNisab
      ? 612.36 * silverPricePerGram
      : 87.48 * goldPricePerGram;
  final liable = nisab > 0 && net >= nisab;
  return ZakatResult(assets, net, nisab, liable, liable ? net * 0.025 : 0);
}
