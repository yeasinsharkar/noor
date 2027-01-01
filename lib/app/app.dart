import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/pin.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../features/app_lock.dart';
import 'router.dart';

class NoorApp extends ConsumerStatefulWidget {
  const NoorApp({super.key});

  @override
  ConsumerState<NoorApp> createState() => _NoorAppState();
}

class _NoorAppState extends ConsumerState<NoorApp>
    with WidgetsBindingObserver {
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.hidden) {
      _backgroundedAt = DateTime.now();
    } else if (lifecycle == AppLifecycleState.resumed) {
      // Re-lock after the app was in the background for a while.
      // Short interruptions (permission dialogs, notification shade)
      // do not force a PIN re-entry.
      final at = _backgroundedAt;
      if (at != null &&
          DateTime.now().difference(at) > const Duration(seconds: 30)) {
        unlockedPinHash.value = null;
      }
      _backgroundedAt = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final mode = switch (state.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      title: 'NOOR · নূর',
      debugShowCheckedModeBanner: false,
      theme: noorTheme(Brightness.light),
      darkTheme: noorTheme(Brightness.dark),
      themeMode: mode,
      routerConfig: noorRouter,
      builder: (context, child) {
        return ValueListenableBuilder<String?>(
          valueListenable: unlockedPinHash,
          builder: (context, unlocked, _) {
            final locked =
                state.pinHash != null && unlocked != state.pinHash;
            return Stack(
              children: [
                child ?? const SizedBox.shrink(),
                if (locked)
                  const Positioned.fill(child: AppLockScreen()),
              ],
            );
          },
        );
      },
    );
  }
}
