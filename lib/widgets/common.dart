import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../data/data_service.dart';

L langOf(WidgetRef ref) => L(ref.watch(appStateProvider).lang);

String fmtTime(DateTime t) {
  var h = t.hour % 12;
  if (h == 0) h = 12;
  final m = t.minute.toString().padLeft(2, '0');
  final ap = t.hour < 12 ? 'AM' : 'PM';
  return '$h:$m $ap';
}

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
      );
}

/// Wraps a screen body that needs bundled data; shows loading/error.
class DataGate extends ConsumerWidget {
  final Widget Function(NoorData data) builder;
  const DataGate({super.key, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(noorDataProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('ডেটা লোড হয়নি · Failed to load data\n$e')),
      data: builder,
    );
  }
}

/// A dua/lesson style card: Arabic (RTL), pronunciation, BN + EN meaning,
/// and a visible source reference. Quranic entries resolve their Arabic
/// and translations from the verified bundled Quran dataset.
class DuaCard extends StatelessWidget {
  final L l;
  final NoorData data;
  final Map<String, dynamic> item;
  final double arabicFont;
  const DuaCard(
      {super.key,
      required this.l,
      required this.data,
      required this.item,
      this.arabicFont = 24});

  @override
  Widget build(BuildContext context) {
    String ar = (item['ar'] as String?) ?? '';
    String bn = (item['bn'] as String?) ?? '';
    String en = (item['en'] as String?) ?? '';
    final ref_ = item['quranRef'] as List?;
    if (ref_ != null) {
      final ayah = data.ayahAt((ref_[0] as num).toInt(), (ref_[1] as num).toInt());
      if (ayah != null) {
        ar = ayah.ar;
        bn = ayah.bn;
        en = ayah.en;
      }
    }
    final pron = (item['pron'] as String?) ?? '';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ar.isNotEmpty) ArabicText(ar, fontSize: arabicFont),
            if (pron.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(pron,
                  style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Theme.of(context).colorScheme.primary)),
            ],
            const SizedBox(height: 8),
            BiText(l, bn, en),
            const SizedBox(height: 8),
            Text('📚 ${item['ref'] ?? ''}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
