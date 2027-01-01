import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/store.dart';
import '../features/asma.dart';
import '../features/calendar.dart';
import '../features/dhikr.dart';
import '../features/dua.dart';
import '../features/hadith.dart';
import '../features/home.dart';
import '../features/knowledge.dart';
import '../features/more.dart';
import '../features/onboarding.dart';
import '../features/prayer.dart';
import '../features/arabic.dart';
import '../features/hajj.dart';
import '../features/quran.dart';
import '../features/ramadan.dart';
import '../features/search.dart';
import '../features/stories.dart';
import '../features/quiz.dart';
import '../features/salah_academy.dart';
import '../features/settings.dart';
import '../features/tracker.dart';
import '../features/zakat_screen.dart';
import '../features/assistant.dart';
import '../features/planner.dart';
import '../features/finance.dart';
import '../features/kids.dart';
import '../features/wallpapers.dart';
import '../features/mosque.dart';
import '../features/mushaf.dart';

final noorRouter = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => _Shell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/quran', builder: (_, __) => const QuranScreen()),
        GoRoute(path: '/prayer', builder: (_, __) => const PrayerScreen()),
        GoRoute(path: '/dhikr', builder: (_, __) => const DhikrScreen()),
        GoRoute(path: '/more', builder: (_, __) => const MoreScreen()),
      ],
    ),
    GoRoute(
        path: '/quran/:surah',
        builder: (_, s) =>
            QuranReaderScreen(surah: int.parse(s.pathParameters['surah']!))),
    GoRoute(path: '/memorize', builder: (_, __) => const MemorizeScreen()),
    GoRoute(path: '/salah', builder: (_, __) => const SalahAcademyScreen()),
    GoRoute(path: '/dua', builder: (_, __) => const DuaScreen()),
    GoRoute(
        path: '/hadith',
        builder: (_, s) =>
            HadithScreen(initialQuery: s.uri.queryParameters['q'] ?? '')),
    GoRoute(path: '/asma', builder: (_, __) => const AsmaScreen()),
    GoRoute(path: '/calendar', builder: (_, __) => const CalendarScreen()),
    GoRoute(path: '/zakat', builder: (_, __) => const ZakatScreen()),
    GoRoute(path: '/tracker', builder: (_, __) => const TrackerScreen()),
    GoRoute(path: '/quiz', builder: (_, __) => const QuizScreen()),
    GoRoute(
        path: '/knowledge', builder: (_, __) => const KnowledgeScreen()),
    GoRoute(path: '/ramadan', builder: (_, __) => const RamadanScreen()),
    GoRoute(path: '/hajj', builder: (_, __) => const HajjScreen()),
    GoRoute(path: '/arabic', builder: (_, __) => const ArabicScreen()),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
    GoRoute(path: '/roadmap', builder: (_, __) => const RoadmapScreen()),
    GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
    GoRoute(path: '/stories', builder: (_, __) => const StoriesScreen()),
    GoRoute(path: '/assistant', builder: (_, __) => const AssistantScreen()),
    GoRoute(path: '/planner', builder: (_, __) => const PlannerScreen()),
    GoRoute(path: '/finance', builder: (_, __) => const FinanceScreen()),
    GoRoute(path: '/kids', builder: (_, __) => const KidsScreen()),
    GoRoute(path: '/wallpapers', builder: (_, __) => const WallpapersScreen()),
    GoRoute(path: '/mosque', builder: (_, __) => const MosqueScreen()),
    GoRoute(path: '/mushaf', builder: (_, __) => const MushafScreen()),
  ],
);

class _Shell extends ConsumerWidget {
  final Widget child;
  const _Shell({required this.child});

  static const _paths = ['/', '/quran', '/prayer', '/dhikr', '/more'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    if (!state.onboarded) return const OnboardingScreen();
    final l = L(state.lang);
    final location = GoRouterState.of(context).uri.path;
    var index = _paths.indexWhere((p) => p == location);
    if (index < 0) index = 0;
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(_paths[i]),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l.t('হোম', 'Home')),
          NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book),
              label: l.t('কুরআন', 'Quran')),
          NavigationDestination(
              icon: const Icon(Icons.mosque_outlined),
              selectedIcon: const Icon(Icons.mosque),
              label: l.t('সালাত', 'Prayer')),
          NavigationDestination(
              icon: const Icon(Icons.fingerprint),
              label: l.t('তাসবীহ', 'Tasbih')),
          NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view),
              label: l.t('আরও', 'More')),
        ],
      ),
    );
  }
}
