import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Bundled, verified datasets (see docs/CONTENT_SOURCES.md).
/// All content is offline: loaded from assets, never from the network.
class Ayah {
  final String ar, en, bn;
  final int juz;
  const Ayah(this.ar, this.en, this.bn, this.juz);
}

class Surah {
  final int number;
  final String nameAr, nameEn, nameTr, revelation;
  final List<Ayah> ayahs;
  const Surah(this.number, this.nameAr, this.nameEn, this.nameTr,
      this.revelation, this.ayahs);
}

class NoorData {
  final List<Surah> surahs;
  final List<Map<String, dynamic>> hadith;
  final List<Map<String, dynamic>> asma;
  final Map<String, dynamic> content;
  /// Tafsir al-Muyassar (Arabic) for Al-Fatihah + last 10 surahs:
  /// surah number -> per-ayah tafsir texts. Empty if asset missing.
  final Map<int, List<String>> tafsir;
  /// Word-by-word (v0.4.0): surah -> ayahs -> words
  /// [{ar, tr?, en?, bn?}]. Coverage: Al-Fatihah + Juz 30.
  final Map<int, List<List<Map<String, dynamic>>>> wordByWord;
  const NoorData(this.surahs, this.hadith, this.asma, this.content,
      [this.tafsir = const {}, this.wordByWord = const {}]);

  List<Map<String, dynamic>>? wordsAt(int surah, int ayah) {
    final list = wordByWord[surah];
    if (list == null || ayah < 1 || ayah > list.length) return null;
    return list[ayah - 1];
  }

  String? tafsirAt(int surah, int ayah) {
    final list = tafsir[surah];
    if (list == null || ayah < 1 || ayah > list.length) return null;
    return list[ayah - 1];
  }

  List<Map<String, dynamic>> listOf(String key) =>
      ((content[key] as List?) ?? []).cast<Map<String, dynamic>>();

  Ayah? ayahAt(int surah, int ayah) {
    if (surah < 1 || surah > surahs.length) return null;
    final s = surahs[surah - 1];
    if (ayah < 1 || ayah > s.ayahs.length) return null;
    return s.ayahs[ayah - 1];
  }

  int get totalAyahs =>
      surahs.fold(0, (sum, s) => sum + s.ayahs.length);
}

Future<NoorData> _load() async {
  final quranRaw = await rootBundle.loadString('assets/data/quran.json');
  final hadithRaw = await rootBundle.loadString('assets/data/hadith.json');
  final asmaRaw = await rootBundle.loadString('assets/data/asma.json');
  final contentRaw = await rootBundle.loadString('assets/data/content.json');

  final q = jsonDecode(quranRaw) as Map<String, dynamic>;
  final surahs = (q['surahs'] as List).map((s) {
    final m = s as Map<String, dynamic>;
    return Surah(
      m['n'] as int,
      m['nameAr'] as String,
      m['nameEn'] as String,
      m['nameTr'] as String,
      m['rev'] as String,
      (m['ayahs'] as List).map((a) {
        final am = a as Map<String, dynamic>;
        return Ayah(am['ar'] as String, am['en'] as String,
            am['bn'] as String, (am['juz'] as num).toInt());
      }).toList(),
    );
  }).toList();

  var tafsir = <int, List<String>>{};
  try {
    final tafsirRaw = await rootBundle.loadString('assets/data/tafsir.json');
    final t = jsonDecode(tafsirRaw) as Map<String, dynamic>;
    tafsir = ((t['surahs'] as Map?) ?? {}).map((k, v) => MapEntry(
        int.parse(k as String), (v as List).cast<String>()));
  } catch (_) {
    // Tafsir is an optional starter dataset; reader hides it if absent.
  }

  var wbw = <int, List<List<Map<String, dynamic>>>>{};
  try {
    final raw = await rootBundle.loadString('assets/data/wordbyword.json');
    final w = jsonDecode(raw) as Map<String, dynamic>;
    wbw = ((w['surahs'] as Map?) ?? {}).map((k, v) => MapEntry(
        int.parse(k as String),
        (v as List)
            .map((a) => (a as List)
                .map((word) => (word as Map).cast<String, dynamic>())
                .toList())
            .toList()));
  } catch (_) {
    // Optional dataset; reader labels coverage honestly if absent.
  }

  return NoorData(
    surahs,
    (jsonDecode(hadithRaw) as List).cast<Map<String, dynamic>>(),
    (jsonDecode(asmaRaw) as List).cast<Map<String, dynamic>>(),
    jsonDecode(contentRaw) as Map<String, dynamic>,
    tafsir,
    wbw,
  );
}

final noorDataProvider = FutureProvider<NoorData>((ref) => _load());
