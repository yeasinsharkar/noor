import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Mushaf-style continuous Arabic reading view (v0.4.0).
/// Uses the bundled verified Uthmani text. This is mushaf-STYLE flow,
/// not exact Madani mushaf page pagination (no page metadata bundled),
/// and the UI labels it as such.
class MushafScreen extends ConsumerStatefulWidget {
  const MushafScreen({super.key});
  @override
  ConsumerState<MushafScreen> createState() => _State();
}

class _State extends ConsumerState<MushafScreen> {
  int _surah = 1;
  int? _juz; // when set, show whole juz instead of one surah
  bool _night = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final bg = _night ? const Color(0xFF101410) : null;
    final fg = _night ? const Color(0xFFE8E3D5) : null;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: Text(l.t('মুসহাফ-ধাঁচে পড়া', 'Mushaf-style Reading')),
        actions: [
          IconButton(
            icon: Icon(_night ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: l.t('রাতের মোড', 'Night mode'),
            onPressed: () => setState(() => _night = !_night),
          ),
          IconButton(
            icon: const Icon(Icons.text_decrease),
            onPressed: () => ref.read(appStateProvider.notifier).update(
                state.copyWith(arabicFont: (state.arabicFont - 2).clamp(18, 44))),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase),
            onPressed: () => ref.read(appStateProvider.notifier).update(
                state.copyWith(arabicFont: (state.arabicFont + 2).clamp(18, 44))),
          ),
        ],
      ),
      body: DataGate(builder: (data) {
        final surahs = _juz == null
            ? [data.surahs[_surah - 1]]
            : data.surahs
                .where((s) => s.ayahs.any((a) => a.juz == _juz))
                .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: BiText(
                  l,
                  'মুসহাফ-ধাঁচের ধারাবাহিক আরবি পাঠ — মাদানী মুসহাফের হুবহু পৃষ্ঠা-বিন্যাস নয়।',
                  'Continuous Arabic in mushaf style — not exact Madani mushaf page pagination.'),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                children: [
                  DropdownButton<int>(
                    value: _juz == null ? _surah : null,
                    hint: Text(l.t('সূরা', 'Surah')),
                    items: [
                      for (final s in data.surahs)
                        DropdownMenuItem(
                            value: s.number,
                            child: Text('${s.number}. ${s.nameEn}')),
                    ],
                    onChanged: (v) => setState(() {
                      _surah = v ?? 1;
                      _juz = null;
                    }),
                  ),
                  const SizedBox(width: 12),
                  DropdownButton<int>(
                    value: _juz,
                    hint: Text(l.t('পারা (জুয)', 'Juz')),
                    items: [
                      for (var j = 1; j <= 30; j++)
                        DropdownMenuItem(value: j, child: Text('${l.t('পারা', 'Juz')} $j')),
                    ],
                    onChanged: (v) => setState(() => _juz = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  for (final s in surahs) ...[
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 22, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: gold),
                          borderRadius: BorderRadius.circular(24),
                          color: emerald.withValues(alpha: 0.08),
                        ),
                        child: Text(
                            '${s.nameAr} · ${s.number}. ${s.nameEn}',
                            style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: fg)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: RichText(
                        textAlign: TextAlign.justify,
                        text: TextSpan(
                          style: TextStyle(
                              fontSize: state.arabicFont + 4,
                              height: 2.1,
                              color: fg ??
                                  Theme.of(context).colorScheme.onSurface),
                          children: [
                            for (var i = 0; i < s.ayahs.length; i++)
                              if (_juz == null || s.ayahs[i].juz == _juz) ...[
                                TextSpan(text: '${s.ayahs[i].ar} '),
                                TextSpan(
                                  text: '﴿${_arabicNum(i + 1)}﴾ ',
                                  style: TextStyle(
                                      color: gold,
                                      fontSize: state.arabicFont - 2),
                                ),
                              ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.arrow_back),
                        label: Text(l.t('আগের সূরা', 'Previous surah')),
                        onPressed: _juz == null && _surah > 1
                            ? () => setState(() => _surah--)
                            : null,
                      ),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(l.t('পরের সূরা', 'Next surah')),
                        onPressed: _juz == null && _surah < 114
                            ? () => setState(() => _surah++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  String _arabicNum(int n) =>
      n.toString().split('').map((d) => '٠١٢٣٤٥٦٧٨٩'[int.parse(d)]).join();
}
