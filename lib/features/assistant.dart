import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/assistant.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/data_service.dart';
import '../widgets/common.dart';

/// Source-based assistant: retrieval from bundled verified sources only.
/// Every answer cites references; no match = honest "not found".
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});
  @override
  ConsumerState<AssistantScreen> createState() => _State();
}

class _Msg {
  final bool fromUser;
  final String text;
  final AssistantAnswer? answer;
  const _Msg(this.fromUser, this.text, [this.answer]);
}

class _State extends ConsumerState<AssistantScreen> {
  final _controller = TextEditingController();
  final _messages = <_Msg>[];

  static const _suggestions = [
    ('ধৈর্য সম্পর্কে কুরআন কী বলে?', 'What does the Quran say about patience?'),
    ('দান-সদকা সম্পর্কে হাদীস', 'Hadith about charity'),
    ('ক্ষমা চাওয়ার দোয়া', 'Dua for forgiveness'),
    ('রোজা সম্পর্কে', 'About fasting'),
  ];

  void _ask(NoorData data, String q) {
    if (q.trim().isEmpty) return;
    setState(() {
      _messages.add(_Msg(true, q.trim()));
      _messages.add(_Msg(false, '', answerFromSources(data, q)));
    });
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = langOf(ref);
    return Scaffold(
      appBar: AppBar(
          title: Text(l.t('ইসলামিক সহায়ক (উৎসভিত্তিক)',
              'Islamic Assistant (source-based)'))),
      body: DataGate(builder: (data) {
        return Column(
          children: [
            Container(
              width: double.infinity,
              color: gold.withValues(alpha: 0.15),
              padding: const EdgeInsets.all(10),
              child: BiText(
                  l,
                  'এই সহায়ক শুধু অ্যাপে সংরক্ষিত যাচাইকৃত উৎস (কুরআন/হাদীস/দোয়া/জ্ঞান) থেকে উত্তর খোঁজে, প্রতিটি উত্তরে রেফারেন্স দেয়। এটি মুফতি নয় — ফতোয়া/রায়ের জন্য যোগ্য আলেমের পরামর্শ নিন।',
                  'This assistant only searches the verified sources bundled in the app (Quran/Hadith/Dua/Knowledge) and cites a reference for every result. It is not a mufti — consult qualified scholars for rulings.'),
            ),
            Expanded(
              child: _messages.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        BiText(l, 'প্রশ্ন লিখুন বা একটি বেছে নিন:',
                            'Type a question or pick one:'),
                        const SizedBox(height: 10),
                        for (final s in _suggestions)
                          Card(
                            child: ListTile(
                              leading: const Icon(Icons.chat_bubble_outline,
                                  color: emerald),
                              title: Text(l.t(s.$1, s.$2)),
                              onTap: () => _ask(data, l.mode == 'en' ? s.$2 : s.$1),
                            ),
                          ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) => _bubble(l, _messages[i]),
                    ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        decoration: InputDecoration(
                          hintText: l.t('প্রশ্ন লিখুন (বাংলা/English)…',
                              'Ask a question (Bangla/English)…'),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        onSubmitted: (v) => _ask(data, v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => _ask(data, _controller.text),
                      child: Text(l.t('খুঁজুন', 'Ask')),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _bubble(L l, _Msg m) {
    if (m.fromUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Card(
          color: emerald.withValues(alpha: 0.15),
          child: Padding(
              padding: const EdgeInsets.all(12), child: Text(m.text)),
        ),
      );
    }
    final a = m.answer!;
    if (!a.found) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: BiText(
              l,
              'অ্যাপে সংরক্ষিত উৎসে এ বিষয়ে কিছু পাওয়া যায়নি। আমি অনুমান করে উত্তর বানাই না — অন্য শব্দে চেষ্টা করুন, অথবা যোগ্য আলেমকে জিজ্ঞাসা করুন।',
              'Nothing was found on this in the bundled sources. I do not invent answers — try different words, or ask a qualified scholar.'),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: BiText(l, 'সংরক্ষিত উৎস থেকে পাওয়া গেছে:',
              'Found in the bundled sources:'),
        ),
        for (final hit in a.hits)
          Card(
            child: ListTile(
              title: Text(l.t(hit.titleBn, hit.titleEn)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BiText(l, hit.snippetBn, hit.snippetEn),
                  const SizedBox(height: 4),
                  Text('📚 ${hit.ref}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: emerald, fontWeight: FontWeight.w600)),
                ],
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 15),
              onTap: () => context.push(hit.route),
            ),
          ),
      ],
    );
  }
}
