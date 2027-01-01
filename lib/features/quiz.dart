import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});
  @override
  ConsumerState<QuizScreen> createState() => _State();
}

class _State extends ConsumerState<QuizScreen> {
  int index = 0;
  int score = 0;
  int? picked;
  bool finished = false;
  String cat = 'all'; // all|quran|hadith|salah|dua|prophets|history
  String diff = 'all'; // all|easy|medium|hard
  bool started = false;

  void _reset() => setState(() {
        index = 0;
        score = 0;
        picked = null;
        finished = false;
        started = false;
      });

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('ইসলামিক কুইজ', 'Islamic Quiz'))),
      body: DataGate(builder: (data) {
        final allQuiz = data.listOf('quiz');
        final quiz = allQuiz
            .where((q) =>
                (cat == 'all' || q['cat'] == cat) &&
                (diff == 'all' || q['diff'] == diff))
            .toList();
        if (!started) {
          final cats = <(String, String, String)>[
            ('all', 'সব বিভাগ', 'All categories'),
            ('quran', 'কুরআন', 'Quran'),
            ('hadith', 'হাদীস', 'Hadith'),
            ('salah', 'সালাত', 'Salah'),
            ('dua', 'দোয়া', 'Dua'),
            ('prophets', 'নবীগণ', 'Prophets'),
            ('history', 'ইতিহাস', 'History'),
          ];
          final diffs = <(String, String, String)>[
            ('all', 'সব স্তর', 'All levels'),
            ('easy', 'সহজ', 'Easy'),
            ('medium', 'মাঝারি', 'Medium'),
            ('hard', 'কঠিন', 'Hard'),
          ];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              BiText(
                  l,
                  'বিভাগ ও স্তর বেছে নিন। প্রতিটি প্রশ্নে রেফারেন্স আছে। মোট ${allQuiz.length}টি যাচাইকৃত প্রশ্ন।',
                  'Choose a category and level. Every question carries a reference. ${allQuiz.length} verified questions in total.'),
              SectionTitle(l.t('বিভাগ', 'Category')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in cats)
                  ChoiceChip(
                    label: Text(
                        '${l.t(c.$2, c.$3)} (${c.$1 == 'all' ? allQuiz.length : allQuiz.where((q) => q['cat'] == c.$1).length})'),
                    selected: cat == c.$1,
                    onSelected: (_) => setState(() => cat = c.$1),
                  ),
              ]),
              SectionTitle(l.t('স্তর', 'Difficulty')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final d in diffs)
                  ChoiceChip(
                    label: Text(l.t(d.$2, d.$3)),
                    selected: diff == d.$1,
                    onSelected: (_) => setState(() => diff = d.$1),
                  ),
              ]),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: emerald,
                    minimumSize: const Size.fromHeight(52)),
                icon: const Icon(Icons.play_arrow),
                label: Text(
                    '${l.t('কুইজ শুরু করুন', 'Start quiz')} (${quiz.length} ${l.t('প্রশ্ন', 'questions')})'),
                onPressed: quiz.isEmpty
                    ? null
                    : () => setState(() {
                          started = true;
                          index = 0;
                          score = 0;
                          picked = null;
                          finished = false;
                        }),
              ),
              if (state.quizHistory.isNotEmpty) ...[
                SectionTitle(l.t('আগের ফলাফল', 'Past results')),
                for (final h in state.quizHistory.reversed.take(8))
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: Text('${h['score']}/${h['total']}'),
                    subtitle: Text(
                        '${h['date']}${h['cat'] != null ? ' · ${h['cat']}' : ''}${h['diff'] != null ? ' · ${h['diff']}' : ''}'),
                  ),
              ],
            ],
          );
        }
        if (finished) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.emoji_events, size: 64, color: gold),
                  const SizedBox(height: 14),
                  Text(
                      '${l.t('আপনার স্কোর', 'Your score')}: $score/${quiz.length}',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    icon: const Icon(Icons.replay),
                    label: Text(l.t('আবার খেলুন', 'Play again')),
                    onPressed: _reset,
                  ),
                ],
              ),
            ),
          );
        }
        final q = quiz[index];
        final optsBn = (q['optsBn'] as List).cast<String>();
        final optsEn = (q['optsEn'] as List).cast<String>();
        final ans = (q['ans'] as num).toInt();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            LinearProgressIndicator(
                value: (index + 1) / quiz.length, minHeight: 8),
            const SizedBox(height: 8),
            Text(
                '${l.t('প্রশ্ন', 'Question')} ${index + 1}/${quiz.length} · ${l.t('স্কোর', 'Score')} $score'),
            const SizedBox(height: 14),
            BiText(l, q['qBn'] as String, q['qEn'] as String,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            for (var i = 0; i < optsBn.length; i++)
              Card(
                color: picked == null
                    ? null
                    : i == ans
                        ? emerald.withValues(alpha: 0.18)
                        : i == picked
                            ? Colors.red.withValues(alpha: 0.15)
                            : null,
                child: ListTile(
                  title: Text(l.t(optsBn[i], optsEn[i])),
                  trailing: picked == null
                      ? null
                      : i == ans
                          ? const Icon(Icons.check_circle, color: emerald)
                          : i == picked
                              ? const Icon(Icons.cancel, color: Colors.red)
                              : null,
                  onTap: picked != null
                      ? null
                      : () => setState(() {
                            picked = i;
                            if (i == ans) score++;
                          }),
                ),
              ),
            if (picked != null) ...[
              const SizedBox(height: 10),
              Text('📚 ${q['ref']}',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: emerald,
                    minimumSize: const Size.fromHeight(50)),
                onPressed: () {
                  if (index + 1 >= quiz.length) {
                    final history = [
                      ...state.quizHistory,
                      {
                        'date': dateKey(DateTime.now()),
                        'score': score,
                        'total': quiz.length,
                        'cat': cat,
                        'diff': diff,
                      }
                    ];
                    ref
                        .read(appStateProvider.notifier)
                        .update(state.copyWith(quizHistory: history));
                    setState(() => finished = true);
                  } else {
                    setState(() {
                      index++;
                      picked = null;
                    });
                  }
                },
                child: Text(index + 1 >= quiz.length
                    ? l.t('ফলাফল দেখুন', 'See result')
                    : l.t('পরবর্তী প্রশ্ন', 'Next question')),
              ),
            ],
            if (state.quizHistory.isNotEmpty) ...[
              SectionTitle(l.t('আগের ফলাফল', 'Past results')),
              for (final h in state.quizHistory.reversed.take(5))
                ListTile(
                  leading: const Icon(Icons.history),
                  title: Text('${h['score']}/${h['total']}'),
                  subtitle: Text('${h['date']}'),
                ),
            ],
          ],
        );
      }),
    );
  }
}
