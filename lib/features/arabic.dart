import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Arabic Learning starter: 28-letter alphabet with sound + example
/// word, daily-vocab flashcards (flip, known/unknown, persisted
/// progress) and a small meaning quiz.
class ArabicScreen extends ConsumerStatefulWidget {
  const ArabicScreen({super.key});
  @override
  ConsumerState<ArabicScreen> createState() => _State();
}

class _State extends ConsumerState<ArabicScreen> {
  String mode = 'alphabet'; // alphabet | flashcards | quiz
  int cardIndex = 0;
  bool flipped = false;

  // Quiz state
  List<Map<String, dynamic>> quizWords = [];
  int quizPos = 0;
  int quizScore = 0;
  int? quizPicked;
  bool quizDone = false;

  void _startQuiz(List<Map<String, dynamic>> vocab) {
    final rnd = math.Random(DateTime.now().millisecondsSinceEpoch);
    final words = [...vocab]..shuffle(rnd);
    setState(() {
      quizWords = words.take(10).toList();
      quizPos = 0;
      quizScore = 0;
      quizPicked = null;
      quizDone = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('আরবি শিক্ষা', 'Arabic Learning'))),
      body: DataGate(builder: (data) {
        final letters = data.listOf('arabicLetters');
        final vocab = data.listOf('vocab');
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l.t('বর্ণমালা (২৮)', 'Alphabet (28)')),
                    selected: mode == 'alphabet',
                    onSelected: (_) => setState(() => mode = 'alphabet'),
                  ),
                  ChoiceChip(
                    label: Text(l.t('শব্দ ফ্ল্যাশকার্ড', 'Vocab flashcards')),
                    selected: mode == 'flashcards',
                    onSelected: (_) => setState(() => mode = 'flashcards'),
                  ),
                  ChoiceChip(
                    label: Text(l.t('কুইজ', 'Quiz')),
                    selected: mode == 'quiz',
                    onSelected: (_) {
                      setState(() => mode = 'quiz');
                      if (quizWords.isEmpty) _startQuiz(vocab);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (mode) {
                'flashcards' => _flashcards(l, state, vocab),
                'quiz' => _quiz(l, vocab),
                _ => _alphabet(l, letters),
              },
            ),
          ],
        );
      }),
    );
  }

  Widget _alphabet(L l, List<Map<String, dynamic>> letters) {
    return GridView.builder(
      padding: const EdgeInsets.all(14),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8),
      itemCount: letters.length,
      itemBuilder: (_, i) {
        final letter = letters[i];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                title: Text(
                    '${letter['ar']}  ·  ${l.t(letter['nameBn'] as String, letter['nameEn'] as String)}',
                    textAlign: TextAlign.center),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                        '${l.t('উচ্চারণ', 'Sound')}: ${l.t(letter['soundBn'] as String, letter['soundEn'] as String)}'),
                    const SizedBox(height: 12),
                    Text(letter['exampleAr'] as String,
                        style: const TextStyle(fontSize: 34)),
                    Text(l.t(letter['exampleBn'] as String,
                        letter['exampleEn'] as String)),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.t('বন্ধ করুন', 'Close')),
                  ),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(letter['ar'] as String,
                    style: const TextStyle(
                        fontSize: 30, fontWeight: FontWeight.bold)),
                Text(l.t(letter['nameBn'] as String,
                        letter['nameEn'] as String),
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _flashcards(
      L l, AppState state, List<Map<String, dynamic>> vocab) {
    if (vocab.isEmpty) return const SizedBox.shrink();
    final idx = cardIndex % vocab.length;
    final word = vocab[idx];
    final known = state.vocabKnown.contains(word['ar']);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
            '${l.t('জানা শব্দ', 'Known words')}: ${state.vocabKnown.length}/${vocab.length} · ${idx + 1}/${vocab.length}'),
        const SizedBox(height: 8),
        LinearProgressIndicator(
            value: vocab.isEmpty
                ? 0
                : state.vocabKnown.length / vocab.length,
            minHeight: 8),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => setState(() => flipped = !flipped),
          child: Card(
            color: flipped ? emerald : null,
            child: Container(
              height: 220,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(20),
              child: flipped
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(l.t(word['bn'] as String, word['en'] as String),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold),
                            textAlign: TextAlign.center),
                        if (l.both)
                          Text(word['en'] as String,
                              style: const TextStyle(color: Colors.white70)),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(word['ar'] as String,
                            style: const TextStyle(fontSize: 44)),
                        const SizedBox(height: 8),
                        Text(
                            '${word['pronBn']} · ${word['translit']}',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant)),
                        const SizedBox(height: 12),
                        Text(l.t('অর্থ দেখতে ট্যাপ করুন', 'Tap to see meaning'),
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: Text(l.t('এখনো শিখছি', 'Still learning')),
                onPressed: () {
                  final next = {...state.vocabKnown}
                    ..remove(word['ar']);
                  ref
                      .read(appStateProvider.notifier)
                      .update(state.copyWith(vocabKnown: next));
                  setState(() {
                    cardIndex++;
                    flipped = false;
                  });
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                icon: Icon(known ? Icons.check_circle : Icons.check),
                label: Text(l.t('জানি', 'I know this')),
                onPressed: () {
                  final next = {...state.vocabKnown, word['ar'] as String};
                  ref
                      .read(appStateProvider.notifier)
                      .update(state.copyWith(vocabKnown: next));
                  setState(() {
                    cardIndex++;
                    flipped = false;
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.arrow_back),
              label: Text(l.t('আগেরটি', 'Previous')),
              onPressed: () => setState(() {
                cardIndex = (cardIndex - 1) % vocab.length;
                flipped = false;
              }),
            ),
            TextButton.icon(
              icon: const Icon(Icons.shuffle),
              label: Text(l.t('এলোমেলো', 'Shuffle')),
              onPressed: () => setState(() {
                cardIndex = math.Random().nextInt(vocab.length);
                flipped = false;
              }),
            ),
            TextButton.icon(
              icon: const Icon(Icons.arrow_forward),
              label: Text(l.t('পরেরটি', 'Next')),
              onPressed: () => setState(() {
                cardIndex++;
                flipped = false;
              }),
            ),
          ],
        ),
      ],
    );
  }

  Widget _quiz(L l, List<Map<String, dynamic>> vocab) {
    if (quizWords.isEmpty) {
      return Center(
        child: FilledButton(
          onPressed: () => _startQuiz(vocab),
          child: Text(l.t('কুইজ শুরু করুন', 'Start quiz')),
        ),
      );
    }
    if (quizDone) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('🎉 ${l.t('স্কোর', 'Score')}: $quizScore/${quizWords.length}',
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _startQuiz(vocab),
              child: Text(l.t('আবার খেলুন', 'Play again')),
            ),
          ],
        ),
      );
    }
    final word = quizWords[quizPos];
    // Deterministic options: correct + next 3 words in the vocab list.
    final start = vocab.indexOf(word);
    final options = [
      word,
      vocab[(start + 7) % vocab.length],
      vocab[(start + 13) % vocab.length],
      vocab[(start + 21) % vocab.length],
    ]..sort((a, b) =>
        (a['ar'] as String).hashCode.compareTo((b['ar'] as String).hashCode));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
            '${l.t('প্রশ্ন', 'Question')} ${quizPos + 1}/${quizWords.length} · ${l.t('স্কোর', 'Score')}: $quizScore'),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(word['ar'] as String,
                    style: const TextStyle(fontSize: 40)),
                Text('${word['pronBn']} · ${word['translit']}'),
                const SizedBox(height: 8),
                Text(l.t('এর অর্থ কী?', 'What does this mean?')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < options.length; i++)
          Card(
            color: quizPicked == null
                ? null
                : options[i]['ar'] == word['ar']
                    ? Colors.green.withValues(alpha: 0.18)
                    : i == quizPicked
                        ? Colors.red.withValues(alpha: 0.18)
                        : null,
            child: ListTile(
              title: Text(
                  l.t(options[i]['bn'] as String, options[i]['en'] as String)),
              trailing: quizPicked != null && options[i]['ar'] == word['ar']
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: quizPicked != null
                  ? null
                  : () => setState(() {
                        quizPicked = i;
                        if (options[i]['ar'] == word['ar']) quizScore++;
                      }),
            ),
          ),
        if (quizPicked != null) ...[
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => setState(() {
              if (quizPos + 1 >= quizWords.length) {
                quizDone = true;
              } else {
                quizPos++;
                quizPicked = null;
              }
            }),
            child: Text(quizPos + 1 >= quizWords.length
                ? l.t('ফলাফল দেখুন', 'See result')
                : l.t('পরের প্রশ্ন', 'Next question')),
          ),
        ],
      ],
    );
  }
}
