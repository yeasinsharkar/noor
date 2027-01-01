import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'audio_cache.dart';
import 'audio_url.dart';

Directory? _docs;

Future<Directory> _base() async =>
    _docs ??= await getApplicationDocumentsDirectory();

Future<String?> cachedPath(int surah, int ayah) async {
  final rel = audioCacheRelativePath(surah, ayah);
  if (rel == null) return null;
  final base = await _base();
  final f = File('${base.path}/$rel');
  return await f.exists() && await f.length() > 0 ? f.path : null;
}

Future<bool> isSurahCached(int surah) async {
  final base = await _base();
  for (final rel in surahCacheRelativePaths(surah)) {
    final f = File('${base.path}/$rel');
    if (!await f.exists() || await f.length() == 0) return false;
  }
  return true;
}

Future<bool> downloadSurah(
  int surah, {
  void Function(int done, int total)? onProgress,
}) async {
  final base = await _base();
  final total = ayahCounts[surah - 1];
  var done = 0;
  for (var ayah = 1; ayah <= total; ayah++) {
    final rel = audioCacheRelativePath(surah, ayah)!;
    final file = File('${base.path}/$rel');
    if (!await file.exists() || await file.length() == 0) {
      final url = ayahAudioUrl(surah, ayah);
      if (url == null) return false;
      final resp = await http.get(Uri.parse(url));
      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) return false;
      await file.parent.create(recursive: true);
      // Temp name first: an interrupted download must never leave a
      // truncated file that looks cached.
      final tmp = File('${file.path}.part');
      await tmp.writeAsBytes(resp.bodyBytes, flush: true);
      await tmp.rename(file.path);
    }
    done++;
    onProgress?.call(done, total);
  }
  return true;
}

Future<int> cacheSizeBytes() async {
  final base = await _base();
  final dir = Directory('${base.path}/noor_audio');
  if (!await dir.exists()) return 0;
  var total = 0;
  await for (final e in dir.list(recursive: true)) {
    if (e is File) total += await e.length();
  }
  return total;
}

Future<void> clearCache() async {
  final base = await _base();
  final dir = Directory('${base.path}/noor_audio');
  if (await dir.exists()) await dir.delete(recursive: true);
}
