import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

/// Nearby mosque / halal food finder (v0.4.0, online only).
/// Data: OpenStreetMap via the public Overpass API (free, ODbL —
/// attribution shown in-app). Coverage depends on OSM mapping in the
/// area; an empty result does not mean no mosque exists nearby.

class PlaceResult {
  final String name;
  final double lat, lng, distanceKm;
  final bool isMosque;
  const PlaceResult(this.name, this.lat, this.lng, this.distanceKm, this.isMosque);
}

double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371.0;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLng = (lng2 - lng1) * math.pi / 180;
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// Parse an Overpass JSON response into sorted place results.
/// Pure function — unit-tested with a fixture.
List<PlaceResult> parseOverpass(
    Map<String, dynamic> json, double lat, double lng) {
  final out = <PlaceResult>[];
  for (final e in (json['elements'] as List?) ?? const []) {
    final m = (e as Map).cast<String, dynamic>();
    final tags = ((m['tags'] as Map?) ?? const {}).cast<String, dynamic>();
    final double? plat =
        (m['lat'] as num?)?.toDouble() ?? (m['center']?['lat'] as num?)?.toDouble();
    final double? plng =
        (m['lon'] as num?)?.toDouble() ?? (m['center']?['lon'] as num?)?.toDouble();
    if (plat == null || plng == null) continue;
    final name = (tags['name'] as String?) ??
        (tags['name:en'] as String?) ??
        (tags['name:bn'] as String?) ??
        '';
    final isMosque = tags['amenity'] == 'place_of_worship';
    out.add(PlaceResult(
      name.isEmpty ? (isMosque ? 'Mosque (unnamed in OSM)' : 'Halal food (unnamed in OSM)') : name,
      plat,
      plng,
      haversineKm(lat, lng, plat, plng),
      isMosque,
    ));
  }
  out.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  return out;
}

String overpassQuery(double lat, double lng, int radiusM) => '''
[out:json][timeout:25];
(
  node["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusM,$lat,$lng);
  way["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusM,$lat,$lng);
  node["amenity"~"restaurant|fast_food|cafe"]["diet:halal"~"yes|only"](around:$radiusM,$lat,$lng);
  way["amenity"~"restaurant|fast_food|cafe"]["diet:halal"~"yes|only"](around:$radiusM,$lat,$lng);
);
out center tags 60;
''';

Future<List<PlaceResult>> fetchNearby(double lat, double lng,
    {int radiusM = 5000}) async {
  final res = await http
      .post(
        Uri.parse('https://overpass-api.de/api/interpreter'),
        headers: {'User-Agent': 'NOOR-Islamic-Companion/0.4 (educational)'},
        body: {'data': overpassQuery(lat, lng, radiusM)},
      )
      .timeout(const Duration(seconds: 30));
  if (res.statusCode != 200) {
    throw Exception('Overpass HTTP ${res.statusCode}');
  }
  return parseOverpass(
      jsonDecode(res.body) as Map<String, dynamic>, lat, lng);
}
