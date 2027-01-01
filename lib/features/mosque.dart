import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/mosque.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Nearby mosque & halal food finder (online, OpenStreetMap/Overpass).
class MosqueScreen extends ConsumerStatefulWidget {
  const MosqueScreen({super.key});
  @override
  ConsumerState<MosqueScreen> createState() => _State();
}

class _State extends ConsumerState<MosqueScreen> {
  bool _loading = false;
  String? _error;
  List<PlaceResult>? _results;
  int _radiusKm = 5;

  Future<void> _search() async {
    final state = ref.read(appStateProvider);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await fetchNearby(state.lat, state.lng,
          radiusM: _radiusKm * 1000);
      if (!mounted) return;
      setState(() {
        _results = r;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'network';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final mosques = _results?.where((r) => r.isMosque).toList() ?? [];
    final food = _results?.where((r) => !r.isMosque).toList() ?? [];
    return Scaffold(
      appBar: AppBar(
          title: Text(l.t('নিকটবর্তী মসজিদ ও হালাল খাবার',
              'Nearby Mosques & Halal Food'))),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          BiText(
              l,
              'অনলাইন ফিচার — OpenStreetMap ডেটা থেকে আপনার সংরক্ষিত অবস্থান (${state.locationName}) এর আশেপাশে খোঁজে। এলাকায় ম্যাপিং কম থাকলে ফলাফল কম আসতে পারে; ফলাফল না আসা মানে মসজিদ নেই এমন নয়।',
              'Online feature — searches OpenStreetMap data around your saved location (${state.locationName}). Sparse mapping means fewer results; no result does not mean no mosque exists.'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              for (final km in [2, 5, 10])
                ChoiceChip(
                  label: Text('$km km'),
                  selected: _radiusKm == km,
                  onSelected: (_) => setState(() => _radiusKm = km),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search),
            label: Text(l.t('খুঁজুন (ইন্টারনেট লাগবে)', 'Search (internet needed)')),
            onPressed: _loading ? null : _search,
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Card(
              color: Colors.red.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: BiText(
                    l,
                    'খোঁজা যায়নি — ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন। অফলাইনে এই ফিচার কাজ করে না।',
                    'Search failed — check your internet connection and retry. This feature does not work offline.'),
              ),
            ),
          ],
          if (_results != null && _results!.isEmpty) ...[
            const SizedBox(height: 14),
            BiText(
                l,
                'এই ব্যাসার্ধে OpenStreetMap-এ কিছু পাওয়া যায়নি। বড় ব্যাসার্ধে চেষ্টা করুন।',
                'Nothing found in OpenStreetMap within this radius. Try a larger radius.'),
          ],
          if (mosques.isNotEmpty) ...[
            SectionTitle('${l.t('মসজিদ', 'Mosques')} (${mosques.length})'),
            for (final m in mosques) _tile(l, m, Icons.mosque),
          ],
          if (food.isNotEmpty) ...[
            SectionTitle(
                '${l.t('হালাল খাবার (OSM ট্যাগ অনুযায়ী)', 'Halal food (per OSM tags)')} (${food.length})'),
            for (final m in food) _tile(l, m, Icons.restaurant_outlined),
            BiText(
                l,
                'হালাল ট্যাগ OpenStreetMap-এ অবদানকারীদের দেওয়া — নিজে যাচাই করে নিন।',
                'Halal tags come from OpenStreetMap contributors — please verify yourself.'),
          ],
          const SizedBox(height: 16),
          Text('Data © OpenStreetMap contributors (ODbL) · overpass-api.de',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _tile(L l, PlaceResult m, IconData icon) => Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: emerald.withValues(alpha: 0.12),
            child: Icon(icon, color: emerald),
          ),
          title: Text(m.name),
          subtitle: Text(
              '${m.distanceKm.toStringAsFixed(1)} km · ${m.lat.toStringAsFixed(4)}, ${m.lng.toStringAsFixed(4)}'),
        ),
      );
}
