// Web stub: no filesystem cache; streaming only (labelled in UI).
Future<String?> cachedPath(int surah, int ayah) async => null;
Future<bool> isSurahCached(int surah) async => false;
Future<bool> downloadSurah(int surah,
        {void Function(int done, int total)? onProgress}) async =>
    false;
Future<int> cacheSizeBytes() async => 0;
Future<void> clearCache() async {}
