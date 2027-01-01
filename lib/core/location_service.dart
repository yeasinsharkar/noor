import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// GPS location + magnetometer compass heading.
///
/// Both are best-effort with honest fallbacks: if permission is
/// denied, location services are off, or the device has no
/// magnetometer (most desktops/web), the UI keeps the manual/preset
/// location and the static bearing dial and says so.

enum GpsResult { ok, serviceOff, denied, deniedForever, failed }

class GpsFix {
  final GpsResult result;
  final double? lat;
  final double? lng;
  const GpsFix(this.result, [this.lat, this.lng]);
}

Future<GpsFix> getGpsLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const GpsFix(GpsResult.serviceOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const GpsFix(GpsResult.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      return const GpsFix(GpsResult.deniedForever);
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return GpsFix(GpsResult.ok, pos.latitude, pos.longitude);
  } catch (_) {
    return const GpsFix(GpsResult.failed);
  }
}

/// Compass heading in degrees (0 = magnetic north, clockwise) from a
/// magnetometer sample with the phone held flat. Pure — unit-tested.
/// Note: magnetic north, not true north; declination is not applied
/// (a degree or two in most of Bangladesh — noted in the UI).
double headingFromMagnetometer(double x, double y) {
  final deg = math.atan2(-x, y) * 180 / math.pi;
  return (deg + 360) % 360;
}

/// Circular smoothing so the dial does not jitter (pure).
double smoothHeading(double previous, double next, {double alpha = 0.18}) {
  var diff = (next - previous) % 360;
  if (diff > 180) diff -= 360;
  return (previous + diff * alpha + 360) % 360;
}

/// Live heading stream, or an empty stream where unsupported.
/// Errors (no sensor) are swallowed into "no data" so the UI can
/// show the static dial honestly.
Stream<double> compassHeadingStream() {
  if (kIsWeb) return const Stream.empty();
  return magnetometerEventStream(
    samplingPeriod: const Duration(milliseconds: 120),
  ).map((e) => headingFromMagnetometer(e.x, e.y)).handleError((_) {});
}
