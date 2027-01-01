import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/pin.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

/// Family & Kids mode: big friendly cards to stories, alphabet, short
/// surahs, quiz and tasbih. Leaving kids mode / opening settings asks
/// for the app-lock PIN when one is set (parent gate). No accounts or
/// community features exist yet — documented, not faked.
class KidsScreen extends ConsumerWidget {
  const KidsScreen({super.key});

  Future<void> _parentGate(
      BuildContext context, WidgetRef ref, String route) async {
    final state = ref.read(appStateProvider);
    final l = L(state.lang);
    if (state.pinHash == null) {
      context.push(route);
      return;
    }
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l.t('অভিভাবকের PIN', 'Parent PIN')),
        content: TextField(
          controller: c,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
              hintText: l.t('PIN দিন', 'Enter PIN')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.t('বাতিল', 'Cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.t('খুলুন', 'Open'))),
        ],
      ),
    );
    if (!context.mounted) return;
    if (ok == true && verifyPin(c.text, state.pinSalt, state.pinHash)) {
      context.push(route);
    } else if (ok == true) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l.t('ভুল PIN।', 'Wrong PIN.'))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = langOf(ref);
    final cards = <(IconData, String, String, String, Color)>[
      (Icons.book_outlined, 'গল্প শুনি', 'Stories', '/stories', emerald),
      (Icons.translate_outlined, 'আরবি বর্ণমালা', 'Arabic Alphabet', '/arabic', gold),
      (Icons.menu_book, 'ছোট সূরা', 'Short Surahs', '/memorize', emerald),
      (Icons.quiz_outlined, 'মজার কুইজ', 'Fun Quiz', '/quiz', gold),
      (Icons.fingerprint, 'তাসবীহ গুনি', 'Count Tasbih', '/dhikr', emerald),
      (Icons.star_outline, 'আল্লাহর ৯৯ নাম', '99 Names of Allah', '/asma', gold),
      (Icons.volunteer_activism, 'ছোট দোয়া', 'Little Duas', '/dua', emerald),
      (Icons.school, 'সালাত শিখি', 'Learn Salah', '/salah', gold),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('শিশু ও পরিবার', 'Kids & Family')),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l.t('অভিভাবক সেটিংস', 'Parent settings'),
            onPressed: () => _parentGate(context, ref, '/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text('🌙 ${l.t('আসসালামু আলাইকুম!', 'Assalamu alaikum!')}',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold, color: emerald)),
          const SizedBox(height: 6),
          BiText(
              l,
              'পরিবারের সবাই মিলে শিখুন। সালাতের সময় হলে সবাইকে মনে করিয়ে দিন — নোটিফিকেশন সেটিংসে চালু করা যায়।',
              'Learn together as a family. Remind everyone at prayer time — notifications can be enabled in Settings.'),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.15,
            children: [
              for (final c in cards)
                Card(
                  color: c.$5.withValues(alpha: 0.10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push(c.$4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(c.$1, size: 44, color: c.$5),
                        const SizedBox(height: 10),
                        Text(l.t(c.$2, c.$3),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          BiText(
              l,
              'অভিভাবকদের জন্য: অ্যাপ লক PIN সেট করা থাকলে সেটিংস খুলতে PIN লাগবে। আলাদা শিশু অ্যাকাউন্ট/কমিউনিটি এখনো নেই — পরবর্তী ধাপে।',
              'For parents: if an app-lock PIN is set, Settings requires it. Separate child accounts/community do not exist yet — later phase.'),
        ],
      ),
    );
  }
}
