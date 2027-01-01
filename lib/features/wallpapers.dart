import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/wallpaper_save.dart';
import '../data/data_service.dart';
import '../widgets/common.dart';

/// In-app generated Islamic wallpapers: gradient + geometric pattern
/// painted in code, with a verified ayah/dua and its reference.
/// No copyrighted images. Save = PNG capture to app documents
/// (Android/iOS); web is preview-only, labelled honestly.

class WallpaperSpec {
  final String id;
  final List<Color> gradient;
  final int? surah; // ayah source, or dua index when null
  final int? ayah;
  final int? duaIndex;
  const WallpaperSpec(this.id, this.gradient,
      {this.surah, this.ayah, this.duaIndex});
}

const wallpaperSpecs = [
  WallpaperSpec('emerald-94-6', [Color(0xFF064E3B), Color(0xFF059669)],
      surah: 94, ayah: 6),
  WallpaperSpec('night-2-286', [Color(0xFF0B1D3A), Color(0xFF14532D)],
      surah: 2, ayah: 286),
  WallpaperSpec('gold-13-28', [Color(0xFF3B2F0B), Color(0xFF92700C)],
      surah: 13, ayah: 28),
  WallpaperSpec('teal-65-3', [Color(0xFF042F2E), Color(0xFF0F766E)],
      surah: 65, ayah: 3),
  WallpaperSpec('plum-dua-wake', [Color(0xFF2E1065), Color(0xFF065F46)],
      duaIndex: 0),
  WallpaperSpec('sand-14-7', [Color(0xFF451A03), Color(0xFFB45309)],
      surah: 14, ayah: 7),
];

/// Resolve (arabic, bn, en, reference) for a spec from verified data.
(String, String, String, String) wallpaperText(
    NoorData data, WallpaperSpec spec) {
  if (spec.surah != null) {
    final a = data.ayahAt(spec.surah!, spec.ayah!)!;
    final s = data.surahs[spec.surah! - 1];
    return (a.ar, a.bn, a.en, '${s.nameEn} ${spec.surah}:${spec.ayah}');
  }
  final d = data.listOf('duas')[spec.duaIndex!];
  return (
    (d['ar'] as String?) ?? '',
    (d['bn'] as String?) ?? '',
    (d['en'] as String?) ?? '',
    (d['ref'] as String?) ?? '',
  );
}

class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const step = 56.0;
    for (var x = -step; x < size.width + step; x += step) {
      for (var y = -step; y < size.height + step; y += step) {
        // Eight-point star-ish diamond lattice.
        final c = Offset(x, y);
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4;
          final r = i.isEven ? 22.0 : 10.0;
          final p = c + Offset(math.cos(angle) * r, math.sin(angle) * r);
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class WallpaperCard extends StatelessWidget {
  final NoorData data;
  final WallpaperSpec spec;
  final L l;
  const WallpaperCard(
      {super.key, required this.data, required this.spec, required this.l});

  @override
  Widget build(BuildContext context) {
    final (ar, bn, en, ref_) = wallpaperText(data, spec);
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: spec.gradient))),
            CustomPaint(painter: _PatternPainter()),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('نور',
                      style: TextStyle(
                          color: Color(0xFFF5C86B),
                          fontSize: 30,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 18),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(ar,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 24, height: 1.9)),
                  ),
                  const SizedBox(height: 16),
                  Text(l.mode == 'en' ? en : bn,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 15, height: 1.5)),
                  if (l.both) ...[
                    const SizedBox(height: 8),
                    Text(en,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13.5,
                            height: 1.45)),
                  ],
                  const SizedBox(height: 16),
                  Text('📖 $ref_',
                      style: const TextStyle(
                          color: Color(0xFFF5C86B), fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WallpapersScreen extends ConsumerWidget {
  const WallpapersScreen({super.key});

  Future<void> _save(BuildContext context, L l, NoorData data,
      WallpaperSpec spec) async {
    final key = GlobalKey();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: SizedBox(
          width: 300,
          child: RepaintBoundary(
            key: key,
            child: WallpaperCard(data: data, spec: spec, l: l),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l.t('বন্ধ করুন', 'Close'))),
          FilledButton.icon(
            icon: const Icon(Icons.download_outlined),
            label: Text(kIsWeb
                ? l.t('ওয়েবে শুধু প্রিভিউ', 'Preview only on web')
                : l.t('PNG সংরক্ষণ', 'Save PNG')),
            onPressed: kIsWeb
                ? null
                : () async {
                    final boundary = key.currentContext!
                        .findRenderObject() as RenderRepaintBoundary;
                    final image = await boundary.toImage(pixelRatio: 3);
                    final bytes =
                        await image.toByteData(format: ui.ImageByteFormat.png);
                    if (bytes == null) return;
                    final path = await saveWallpaperPng(
                        bytes.buffer.asUint8List(), 'noor-${spec.id}');
                    if (!dialogContext.mounted) return;
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(path == null
                            ? l.t('সংরক্ষণ ব্যর্থ হয়েছে।', 'Save failed.')
                            : '${l.t('সংরক্ষিত হয়েছে', 'Saved')}: $path')));
                  },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = langOf(ref);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('ইসলামিক ওয়ালপেপার', 'Islamic Wallpapers'))),
      body: DataGate(builder: (data) {
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            BiText(
                l,
                'অ্যাপেই তৈরি ওয়ালপেপার — যাচাইকৃত আয়াত/দোয়া ও রেফারেন্সসহ। ট্যাপ করে বড় দেখুন ও PNG সংরক্ষণ করুন${kIsWeb ? ' (ওয়েবে শুধু প্রিভিউ)' : ''}।',
                'Wallpapers generated in-app with verified ayah/dua and references. Tap to preview large and save as PNG${kIsWeb ? ' (preview only on web)' : ''}.'),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 9 / 16,
              children: [
                for (final spec in wallpaperSpecs)
                  InkWell(
                    onTap: () => _save(context, l, data, spec),
                    child: WallpaperCard(data: data, spec: spec, l: l),
                  ),
              ],
            ),
          ],
        );
      }),
    );
  }
}
