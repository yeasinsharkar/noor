// Quran ayah audio URL builder.
//
// Source: Islamic Network CDN (cdn.islamic.network), recitation of
// Mishary Rashid Alafasy, 128 kbps, one MP3 per ayah addressed by the
// *global* ayah number (1..6236). Verified reachable 2027-01-01:
// ayah 1 (1:1) and ayah 6222 (112:1) returned HTTP 200 audio/mpeg.
// Audio is streamed online only; nothing is bundled or downloaded.
// See docs/CONTENT_SOURCES.md for the licensing note.

// Ayah counts per surah (standard Madani mushaf numbering).
// A unit test cross-checks this against the bundled Quran dataset.
const ayahCounts = <int>[
  7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
  128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34,
  30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29,
  18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12,
  30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25,
  22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9,
  5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
];

/// Global ayah number (1-based) for [surah]:[ayah], or null if invalid.
int? globalAyahNumber(int surah, int ayah) {
  if (surah < 1 || surah > 114) return null;
  if (ayah < 1 || ayah > ayahCounts[surah - 1]) return null;
  var sum = ayah;
  for (var i = 0; i < surah - 1; i++) {
    sum += ayahCounts[i];
  }
  return sum;
}

/// Streaming URL for one ayah's recitation, or null if invalid.
String? ayahAudioUrl(int surah, int ayah) {
  final n = globalAyahNumber(surah, ayah);
  if (n == null) return null;
  return 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$n.mp3';
}
