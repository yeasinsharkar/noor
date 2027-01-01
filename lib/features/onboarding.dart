import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/store.dart';
import '../core/theme.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _State();
}

class _State extends ConsumerState<OnboardingScreen> {
  int page = 0;
  String lang = 'both'; // default: Bangla + English together

  @override
  Widget build(BuildContext context) {
    final pages = <(IconData, String, String)>[
      (
        Icons.nightlight_round,
        'নূর (NOOR) — আপনার সম্পূর্ণ ইসলামিক সঙ্গী',
        'Your Complete Islamic Companion — Quran, prayer, dua, dhikr and learning, fully offline.'
      ),
      (
        Icons.menu_book,
        'সম্পূর্ণ কুরআন অফলাইনে',
        'All 114 surahs with Arabic, Bangla and English translation — no internet needed.'
      ),
      (
        Icons.mosque,
        'সালাতের সময় ও কিবলা',
        'Offline prayer times and Qibla direction for your location, with live countdown.'
      ),
    ];
    final (icon, bn, en) = pages[page];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              CircleAvatar(
                radius: 52,
                backgroundColor: emerald,
                child: Icon(icon, size: 52, color: Colors.white),
              ),
              const SizedBox(height: 24),
              const Text('نُور',
                  style: TextStyle(fontSize: 44, color: gold, height: 1.2)),
              const SizedBox(height: 12),
              Text(bn,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(en,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color:
                          Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 28),
              Text('ভাষা বেছে নিন · Choose language',
                  style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('বাংলা + English (Both)'),
                    selected: lang == 'both',
                    onSelected: (_) => setState(() => lang = 'both'),
                  ),
                  ChoiceChip(
                    label: const Text('শুধু বাংলা'),
                    selected: lang == 'bn',
                    onSelected: (_) => setState(() => lang = 'bn'),
                  ),
                  ChoiceChip(
                    label: const Text('English only'),
                    selected: lang == 'en',
                    onSelected: (_) => setState(() => lang = 'en'),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == page ? emerald : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: emerald,
                    minimumSize: const Size.fromHeight(52)),
                onPressed: () {
                  if (page < pages.length - 1) {
                    setState(() => page++);
                  } else {
                    final s = ref.read(appStateProvider);
                    ref.read(appStateProvider.notifier).update(
                        s.copyWith(onboarded: true, lang: lang));
                  }
                },
                child: Text(page < pages.length - 1
                    ? 'পরবর্তী · Next'
                    : 'শুরু করুন · Get started'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
