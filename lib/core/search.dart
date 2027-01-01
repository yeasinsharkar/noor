import '../data/data_service.dart';

/// Global search across the bundled, verified datasets (offline).
/// Pure logic — unit-tested. Results are grouped by kind and each
/// carries a route the UI can navigate to.

enum SearchKind { quran, hadith, dua, asma, knowledge, story }

class SearchHit {
  final SearchKind kind;
  final String titleBn;
  final String titleEn;
  final String snippetBn;
  final String snippetEn;
  final String ref;
  final String route;
  const SearchHit({
    required this.kind,
    required this.titleBn,
    required this.titleEn,
    required this.snippetBn,
    required this.snippetEn,
    required this.ref,
    required this.route,
  });
}

String _norm(String s) => s.toLowerCase().trim();

/// Strip Arabic diacritics/tatweel so plain-typed Arabic still matches
/// the Uthmani text.
String normalizeArabic(String s) => s
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640\u06D6-\u06ED]'), '')
    .replaceAll('ٱ', 'ا')
    .replaceAll('إ', 'ا')
    .replaceAll('أ', 'ا')
    .replaceAll('آ', 'ا');

bool _contains(String haystack, String query) {
  final q = _norm(query);
  if (q.isEmpty) return false;
  return _norm(haystack).contains(q) ||
      normalizeArabic(haystack).contains(normalizeArabic(query.trim()));
}

String _clip(String s, [int max = 140]) =>
    s.length <= max ? s : '${s.substring(0, max)}…';

/// Search everything. [limitPerKind] caps each group so a common word
/// does not flood the UI. Quran search scans all 6,236 ayahs
/// (Arabic/BN/EN) — fast enough on-device for a typed query.
Map<SearchKind, List<SearchHit>> globalSearch(
  NoorData data,
  String query, {
  int limitPerKind = 20,
}) {
  final result = <SearchKind, List<SearchHit>>{
    for (final k in SearchKind.values) k: [],
  };
  if (query.trim().length < 2) return result;

  // Quran ayahs + surah names.
  final quran = result[SearchKind.quran]!;
  for (final s in data.surahs) {
    if (quran.length >= limitPerKind) break;
    if (_contains(s.nameEn, query) ||
        _contains(s.nameTr, query) ||
        _contains(s.nameAr, query)) {
      quran.add(SearchHit(
        kind: SearchKind.quran,
        titleBn: 'সূরা ${s.number} · ${s.nameTr}',
        titleEn: 'Surah ${s.number} · ${s.nameEn}',
        snippetBn: '${s.ayahs.length} আয়াত · ${s.revelation}',
        snippetEn: '${s.ayahs.length} ayahs · ${s.revelation}',
        ref: 'Surah ${s.number}',
        route: '/quran/${s.number}',
      ));
    }
  }
  for (final s in data.surahs) {
    if (quran.length >= limitPerKind) break;
    for (var i = 0; i < s.ayahs.length; i++) {
      if (quran.length >= limitPerKind) break;
      final a = s.ayahs[i];
      if (_contains(a.ar, query) ||
          _contains(a.bn, query) ||
          _contains(a.en, query)) {
        quran.add(SearchHit(
          kind: SearchKind.quran,
          titleBn: 'সূরা ${s.number}:${i + 1} · ${s.nameTr}',
          titleEn: 'Surah ${s.number}:${i + 1} · ${s.nameEn}',
          snippetBn: _clip(a.bn),
          snippetEn: _clip(a.en),
          ref: '${s.number}:${i + 1}',
          route: '/quran/${s.number}',
        ));
      }
    }
  }

  for (final h in data.hadith) {
    if (result[SearchKind.hadith]!.length >= limitPerKind) break;
    if (_contains(h['en'] as String, query) ||
        _contains(h['bn'] as String, query) ||
        _contains(h['ar'] as String, query) ||
        _contains('${h['collection']} ${h['number']}', query)) {
      result[SearchKind.hadith]!.add(SearchHit(
        kind: SearchKind.hadith,
        titleBn: '${h['collectionBn']} ${h['number']}',
        titleEn: '${h['collection']} ${h['number']}',
        snippetBn: _clip((h['bn'] as String).isEmpty
            ? h['en'] as String
            : h['bn'] as String),
        snippetEn: _clip(h['en'] as String),
        ref: '${h['collection']} ${h['number']} · ${h['grade']}',
        route: '/hadith?q=${h['number']}',
      ));
    }
  }

  for (final d in data.listOf('duas')) {
    if (result[SearchKind.dua]!.length >= limitPerKind) break;
    final titleBn = (d['titleBn'] as String?) ?? '';
    final titleEn = (d['titleEn'] as String?) ?? '';
    if (_contains(titleBn, query) ||
        _contains(titleEn, query) ||
        _contains((d['bn'] as String?) ?? '', query) ||
        _contains((d['en'] as String?) ?? '', query) ||
        _contains((d['ar'] as String?) ?? '', query)) {
      result[SearchKind.dua]!.add(SearchHit(
        kind: SearchKind.dua,
        titleBn: titleBn,
        titleEn: titleEn,
        snippetBn: _clip((d['bn'] as String?) ?? ''),
        snippetEn: _clip((d['en'] as String?) ?? ''),
        ref: (d['ref'] as String?) ?? '',
        route: '/dua',
      ));
    }
  }

  for (final a in data.asma) {
    if (result[SearchKind.asma]!.length >= limitPerKind) break;
    if (_contains(a['translit'] as String, query) ||
        _contains(a['bnPron'] as String, query) ||
        _contains(a['bn'] as String, query) ||
        _contains(a['en'] as String, query) ||
        _contains(a['ar'] as String, query)) {
      result[SearchKind.asma]!.add(SearchHit(
        kind: SearchKind.asma,
        titleBn: '${a['n']}. ${a['bnPron']}',
        titleEn: '${a['n']}. ${a['translit']}',
        snippetBn: a['bn'] as String,
        snippetEn: a['en'] as String,
        ref: a['ar'] as String,
        route: '/asma',
      ));
    }
  }

  for (final k in data.listOf('knowledge')) {
    if (result[SearchKind.knowledge]!.length >= limitPerKind) break;
    if (_contains(k['titleBn'] as String, query) ||
        _contains(k['titleEn'] as String, query) ||
        _contains(k['bodyBn'] as String, query) ||
        _contains(k['bodyEn'] as String, query)) {
      result[SearchKind.knowledge]!.add(SearchHit(
        kind: SearchKind.knowledge,
        titleBn: k['titleBn'] as String,
        titleEn: k['titleEn'] as String,
        snippetBn: _clip(k['bodyBn'] as String),
        snippetEn: _clip(k['bodyEn'] as String),
        ref: (k['ref'] as String?) ?? '',
        route: '/knowledge',
      ));
    }
  }

  for (final st in data.listOf('stories')) {
    if (result[SearchKind.story]!.length >= limitPerKind) break;
    if (_contains((st['titleBn'] as String?) ?? '', query) ||
        _contains((st['titleEn'] as String?) ?? '', query) ||
        _contains((st['bodyBn'] as String?) ?? '', query) ||
        _contains((st['bodyEn'] as String?) ?? '', query)) {
      result[SearchKind.story]!.add(SearchHit(
        kind: SearchKind.story,
        titleBn: (st['titleBn'] as String?) ?? '',
        titleEn: (st['titleEn'] as String?) ?? '',
        snippetBn: _clip((st['bodyBn'] as String?) ?? ''),
        snippetEn: _clip((st['bodyEn'] as String?) ?? ''),
        ref: (st['ref'] as String?) ?? '',
        route: '/stories',
      ));
    }
  }

  return result;
}

int totalHits(Map<SearchKind, List<SearchHit>> r) =>
    r.values.fold(0, (sum, list) => sum + list.length);
