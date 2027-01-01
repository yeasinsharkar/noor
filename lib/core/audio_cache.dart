import 'package:flutter/foundation.dart';

import 'audio_cache_impl.dart'
    if (dart.library.io) 'audio_cache_io.dart' as impl;
import 'audio_url.dart';

/// Offline ayah-audio cache.
///
/// Downloads the same Alafasy ayah MP3s used for streaming (Islamic
/// Network CDN, see docs/CONTENT_SOURCES.md) into the app documents
/// directory, one file per ayah:
///   <docs>/noor_audio/s{surah}/a{globalAyah}.mp3
/// The reader plays from cache when the file exists, else streams.
///
/// Web: no app-documents filesystem, so caching is honestly
/// unavailable (streaming only). The download/playback path itself
/// needs a real device to verify; path/layout logic is unit-tested.

/// Relative cache path for one ayah (pure, unit-tested).
String? audioCacheRelativePath(int surah, int ayah) {
  final global = globalAyahNumber(surah, ayah);
  if (global == null) return null;
  return 'noor_audio/s$surah/a$global.mp3';
}

/// All relative paths needed to cache a whole surah (pure).
List<String> surahCacheRelativePaths(int surah) {
  if (surah < 1 || surah > 114) return const [];
  return [
    for (var a = 1; a <= ayahCounts[surah - 1]; a++)
      audioCacheRelativePath(surah, a)!,
  ];
}

bool get audioCacheSupported => !kIsWeb;

class AudioCache {
  /// Absolute path of a cached ayah file, or null if not cached/web.
  static Future<String?> cachedPath(int surah, int ayah) =>
      impl.cachedPath(surah, ayah);

  static Future<bool> isSurahCached(int surah) => impl.isSurahCached(surah);

  /// Download every ayah of [surah]; [onProgress] gets (done, total).
  /// Already-cached ayahs are skipped, so retrying resumes.
  static Future<bool> downloadSurah(
    int surah, {
    void Function(int done, int total)? onProgress,
  }) =>
      impl.downloadSurah(surah, onProgress: onProgress);

  static Future<int> cacheSizeBytes() => impl.cacheSizeBytes();

  static Future<void> clearCache() => impl.clearCache();

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
