import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/location_service.dart';
import '../core/prayer_calc.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

const locationPresets = <(String, double, double, double)>[
  ('জামালপুর · Jamalpur', 24.9196, 89.9376, 6),
  ('ঢাকা · Dhaka', 23.8103, 90.4125, 6),
  ('চট্টগ্রাম · Chattogram', 22.3569, 91.7832, 6),
  ('মক্কা · Makkah', 21.4225, 39.8262, 3),
  ('মদীনা · Madinah', 24.4672, 39.6111, 3),
  ('লন্ডন · London', 51.5074, -0.1278, 0),
  ('নিউ ইয়র্ক · New York', 40.7128, -74.0060, -5),
];

class PrayerScreen extends ConsumerStatefulWidget {
  const PrayerScreen({super.key});
  @override
  ConsumerState<PrayerScreen> createState() => _State();
}

class _State extends ConsumerState<PrayerScreen> {
  Timer? _timer;
  DateTime now = DateTime.now();
  StreamSubscription<double>? _compassSub;
  double? _heading; // live magnetic heading, null = no sensor data
  bool _gpsBusy = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
    _compassSub = compassHeadingStream().listen((h) {
      if (!mounted) return;
      setState(() {
        _heading = _heading == null ? h : smoothHeading(_heading!, h);
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _compassSub?.cancel();
    super.dispose();
  }

  Future<void> _useGps(AppState state, L l) async {
    setState(() => _gpsBusy = true);
    final fix = await getGpsLocation();
    if (!mounted) return;
    setState(() => _gpsBusy = false);
    switch (fix.result) {
      case GpsResult.ok:
        // Device timezone offset so prayer wall-clock times match.
        final tz = DateTime.now().timeZoneOffset.inMinutes / 60.0;
        ref.read(appStateProvider.notifier).update(state.copyWith(
              lat: fix.lat,
              lng: fix.lng,
              tzOffset: tz,
              locationName: l.t('GPS অবস্থান', 'GPS location'),
            ));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(l.t(
                'GPS অবস্থান সেট হয়েছে: ${fix.lat!.toStringAsFixed(4)}, ${fix.lng!.toStringAsFixed(4)}',
                'GPS location set: ${fix.lat!.toStringAsFixed(4)}, ${fix.lng!.toStringAsFixed(4)}'))));
      case GpsResult.serviceOff:
        _gpsSnack(l.t('ডিভাইসের লোকেশন/GPS বন্ধ আছে — চালু করে আবার চেষ্টা করুন, অথবা নিচের প্রিসেট/ম্যানুয়াল অবস্থান ব্যবহার করুন।',
            'Device location/GPS is off — turn it on and retry, or use a preset/manual location below.'));
      case GpsResult.denied:
        _gpsSnack(l.t('লোকেশনের অনুমতি দেওয়া হয়নি — প্রিসেট/ম্যানুয়াল অবস্থান ব্যবহার করা যাবে।',
            'Location permission denied — presets/manual location still work.'));
      case GpsResult.deniedForever:
        _gpsSnack(l.t('লোকেশনের অনুমতি স্থায়ীভাবে বন্ধ — সিস্টেম সেটিংসে অনুমতি দিন, অথবা প্রিসেট/ম্যানুয়াল ব্যবহার করুন।',
            'Location permission permanently denied — allow it in system settings, or use presets/manual.'));
      case GpsResult.failed:
        _gpsSnack(l.t('GPS অবস্থান পাওয়া যায়নি — প্রিসেট/ম্যানুয়াল অবস্থান ব্যবহার করুন।',
            'Could not get GPS location — use presets/manual location.'));
    }
  }

  void _gpsSnack(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final times = computePrayerTimes(
      date: now,
      lat: state.lat,
      lng: state.lng,
      tzOffsetHours: state.tzOffset,
      method: methodById(state.methodId),
      asrFactor: state.madhab == 'hanafi' ? 2 : 1,
      adjustments: state.adjustments,
    );
    final bearing = qiblaBearing(state.lat, state.lng);

    return Scaffold(
      appBar: AppBar(title: Text(l.t('সালাত ও কিবলা', 'Prayer & Qibla'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(state.locationName,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          Text(
              '${methodById(state.methodId).nameBn} · ${methodById(state.methodId).nameEn} · ${state.madhab == 'hanafi' ? l.t('হানাফী আসর', 'Hanafi Asr') : l.t('শাফেয়ী আসর', "Shafi'i Asr")}'),
          const SizedBox(height: 12),
          for (final p in times.ordered)
            Card(
              color: p.$3.isAfter(now) &&
                      times.ordered
                              .where((x) => x.$3.isAfter(now))
                              .first
                              .$2 ==
                          p.$2
                  ? emerald.withValues(alpha: 0.12)
                  : null,
              child: ListTile(
                leading: Icon(
                    p.$2 == 'Sunrise' ? Icons.wb_sunny_outlined : Icons.mosque,
                    color: emerald),
                title: Text(l.t(p.$1, p.$2),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: Text(fmtTime(p.$3),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          SectionTitle(l.t('কিবলার দিক', 'Qibla direction')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _QiblaDial(bearing: bearing, heading: _heading),
                  const SizedBox(height: 12),
                  Text(
                    '${bearing.toStringAsFixed(1)}° ${l.t('উত্তর থেকে', 'from North')} · ${compassPoint(bearing, bangla: true)} · ${compassPoint(bearing, bangla: false)}',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  if (_heading != null) ...[
                    Text(
                      '${l.t('লাইভ কম্পাস', 'Live compass')}: ${_heading!.toStringAsFixed(0)}° · '
                      '${((bearing - _heading! + 540) % 360 - 180).abs() < 5 ? l.t('✅ কিবলার দিকে আছেন', '✅ Facing the Qibla') : l.t('সবুজ তীরের দিকে ঘুরুন', 'Turn towards the green arrow')}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    BiText(
                        l,
                        'ফোন সমতল ধরে ধীরে ঘুরুন; ডায়াল লাইভ ঘুরবে। নির্ভুলতার জন্য ফোনটি ৮-আকৃতিতে নাড়িয়ে কম্পাস ক্যালিব্রেট করুন, ধাতব বস্তু/চুম্বক থেকে দূরে থাকুন। এটি চৌম্বক উত্তর (ম্যাগনেটিক), প্রকৃত উত্তরের সাথে সামান্য পার্থক্য হতে পারে।',
                        'Hold the phone flat and turn slowly; the dial rotates live. Calibrate by waving the phone in a figure-8, away from metal/magnets. This is magnetic north, which can differ slightly from true north.'),
                  ] else
                    BiText(
                        l,
                        'এই ডিভাইসে কম্পাস সেন্সরের তথ্য পাওয়া যাচ্ছে না (ওয়েব/ডেস্কটপে সাধারণত থাকে না)। ফোনের কম্পাস অ্যাপে উত্তর মিলিয়ে উপরের ডিগ্রি অনুযায়ী ঘুরুন।',
                        'No compass sensor data on this device (common on web/desktop). Align north with a compass app, then turn to the bearing above.'),
                ],
              ),
            ),
          ),
          SectionTitle(l.t('অবস্থান', 'Location')),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: emerald),
            icon: _gpsBusy
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.my_location),
            label: Text(l.t('GPS দিয়ে আমার অবস্থান', 'Use my GPS location')),
            onPressed: _gpsBusy ? null : () => _useGps(state, l),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in locationPresets)
                ChoiceChip(
                  label: Text(preset.$1),
                  selected: state.locationName == preset.$1,
                  onSelected: (_) => ref
                      .read(appStateProvider.notifier)
                      .update(state.copyWith(
                        locationName: preset.$1,
                        lat: preset.$2,
                        lng: preset.$3,
                        tzOffset: preset.$4,
                      )),
                ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_location_alt_outlined),
            label: Text(l.t('ম্যানুয়াল অক্ষাংশ/দ্রাঘিমাংশ', 'Manual latitude/longitude')),
            onPressed: () => _manualLocation(context, state, l),
          ),
          const SizedBox(height: 14),
          Text(
            l.t('সময় অফলাইনে সৌর হিসাব দিয়ে গণনা করা। স্থানীয় মসজিদের সময়ের সাথে মিলিয়ে নিন; সেটিংসে মিনিট সমন্বয় করা যায়।',
                'Times are calculated offline from solar position. Compare with your local mosque; minute adjustments are in Settings.'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Future<void> _manualLocation(
      BuildContext context, AppState state, L l) async {
    final latC = TextEditingController(text: state.lat.toString());
    final lngC = TextEditingController(text: state.lng.toString());
    final tzC = TextEditingController(text: state.tzOffset.toString());
    final nameC = TextEditingController(text: state.locationName);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l.t('ম্যানুয়াল অবস্থান', 'Manual location')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: nameC,
                decoration:
                    InputDecoration(labelText: l.t('নাম', 'Name'))),
            TextField(
                controller: latC,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: const InputDecoration(labelText: 'Latitude')),
            TextField(
                controller: lngC,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: const InputDecoration(labelText: 'Longitude')),
            TextField(
                controller: tzC,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: InputDecoration(
                    labelText: l.t('UTC অফসেট (ঘণ্টা)', 'UTC offset (hours)'))),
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
    );
    if (ok == true) {
      final lat = double.tryParse(latC.text);
      final lng = double.tryParse(lngC.text);
      final tz = double.tryParse(tzC.text);
      if (lat != null && lng != null && tz != null) {
        ref.read(appStateProvider.notifier).update(state.copyWith(
              lat: lat.clamp(-90, 90),
              lng: lng.clamp(-180, 180),
              tzOffset: tz.clamp(-12, 14),
              locationName: nameC.text.trim().isEmpty
                  ? state.locationName
                  : nameC.text.trim(),
            ));
      }
    }
  }
}

class _QiblaDial extends StatelessWidget {
  final double bearing;
  final double? heading;
  const _QiblaDial({required this.bearing, this.heading});

  @override
  Widget build(BuildContext context) {
    // With a live heading, rotate the whole dial so the Qibla arrow
    // points the way the user must turn; without one, north is up.
    final rotation = heading == null ? 0.0 : -heading! * math.pi / 180;
    return Transform.rotate(
      angle: rotation,
      child: SizedBox(
        width: 210,
        height: 210,
        child: CustomPaint(
          painter: _DialPainter(
              bearing, Theme.of(context).colorScheme.onSurface),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  final double bearing;
  final Color fg;
  _DialPainter(this.bearing, this.fg);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 18;
    final ring = Paint()
      ..color = emerald.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, r, ring);
    for (var deg = 0; deg < 360; deg += 15) {
      final a = (deg - 90) * math.pi / 180;
      final major = deg % 90 == 0;
      final p1 = center + Offset(math.cos(a), math.sin(a)) * (r - (major ? 14 : 8));
      final p2 = center + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = fg.withValues(alpha: major ? 0.9 : 0.4)
            ..strokeWidth = major ? 2.4 : 1.2);
    }
    const labels = ['N', 'E', 'S', 'W'];
    for (var i = 0; i < 4; i++) {
      final a = (i * 90 - 90) * math.pi / 180;
      final pos = center + Offset(math.cos(a), math.sin(a)) * (r - 30);
      final tp = TextPainter(
        text: TextSpan(
            text: labels[i],
            style: TextStyle(
                color: i == 0 ? gold : fg,
                fontSize: 17,
                fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }
    // Qibla needle
    final a = (bearing - 90) * math.pi / 180;
    final tip = center + Offset(math.cos(a), math.sin(a)) * (r - 6);
    canvas.drawLine(
        center,
        tip,
        Paint()
          ..color = emerald
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
    canvas.drawCircle(tip, 7, Paint()..color = gold);
    canvas.drawCircle(center, 6, Paint()..color = emerald);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.bearing != bearing;
}
