import '../data/data_service.dart';
import 'search.dart';

/// Source-based Islamic assistant (v0.4.0) — retrieval only, NO LLM.
///
/// It answers exclusively by searching the bundled, verified datasets
/// (Quran / Hadith / Dua / 99 Names / Knowledge / Stories) and citing
/// the reference of every result. When nothing matches it says so
/// instead of inventing an answer. It is not a mufti and does not
/// issue rulings; the UI shows that disclaimer permanently.

class AssistantAnswer {
  final bool found;
  final List<SearchHit> hits;
  const AssistantAnswer(this.found, this.hits);
}

const _stopEn = {
  'what', 'is', 'the', 'a', 'an', 'about', 'tell', 'me', 'please',
  'how', 'why', 'when', 'who', 'in', 'of', 'to', 'for', 'and', 'or',
  'does', 'do', 'can', 'i', 'islam', 'islamic', 'quran', 'hadith',
  'say', 'says', 'said', 'give', 'show', 'explain',
};
const _stopBn = {
  'কি', 'কী', 'সম্পর্কে', 'বলুন', 'বলো', 'জানতে', 'চাই', 'আমাকে',
  'কুরআন', 'হাদীস', 'হাদিস', 'ইসলাম', 'কেমন', 'কেন', 'কীভাবে',
  'কিভাবে', 'দিন', 'দাও', 'ব্যাখ্যা', 'করুন', 'আছে', 'হয়',
};

/// Extract meaningful keywords (BN + EN) from a question.
List<String> assistantKeywords(String question) {
  final words = question
      .toLowerCase()
      .replaceAll(RegExp(r'[?।.,!;:"()\[\]]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.length >= 3)
      .where((w) => !_stopEn.contains(w) && !_stopBn.contains(w))
      .toList();
  // Keep order, drop duplicates.
  final seen = <String>{};
  return words.where(seen.add).toList();
}

/// Answer [question] from bundled sources only. Ranking: hits matching
/// more distinct keywords first, then Quran > Hadith > Dua > Knowledge
/// > Story > Names (stable, explainable — no model involved).
AssistantAnswer answerFromSources(NoorData data, String question,
    {int maxHits = 6}) {
  final keywords = assistantKeywords(question);
  if (keywords.isEmpty) return const AssistantAnswer(false, []);

  final scored = <String, (SearchHit, int)>{}; // route+ref -> (hit, score)
  for (final kw in keywords) {
    final groups = globalSearch(data, kw, limitPerKind: 8);
    for (final entry in groups.entries) {
      for (final hit in entry.value) {
        final key = '${hit.kind}|${hit.ref}|${hit.titleEn}';
        final prev = scored[key];
        scored[key] = (hit, (prev?.$2 ?? 0) + 1);
      }
    }
  }
  if (scored.isEmpty) return const AssistantAnswer(false, []);

  const kindRank = {
    SearchKind.quran: 0,
    SearchKind.hadith: 1,
    SearchKind.dua: 2,
    SearchKind.knowledge: 3,
    SearchKind.story: 4,
    SearchKind.asma: 5,
  };
  final hits = scored.values.toList()
    ..sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      if (byScore != 0) return byScore;
      return kindRank[a.$1.kind]!.compareTo(kindRank[b.$1.kind]!);
    });
  return AssistantAnswer(true, hits.take(maxHits).map((e) => e.$1).toList());
}
