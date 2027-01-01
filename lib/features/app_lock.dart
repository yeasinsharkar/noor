import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n.dart';
import '../core/pin.dart';
import '../core/store.dart';
import '../core/theme.dart';

/// Full-screen PIN entry shown when app lock is on and the session has
/// not unlocked yet. Wrong PINs are counted and entry briefly pauses
/// after repeated failures.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});
  @override
  ConsumerState<AppLockScreen> createState() => _State();
}

class _State extends ConsumerState<AppLockScreen> {
  String entry = '';
  int failures = 0;
  bool coolingDown = false;

  void _digit(String d, AppState state, L l) {
    if (coolingDown || entry.length >= 8) return;
    HapticFeedback.selectionClick();
    setState(() => entry += d);
    // Try unlock as soon as a plausible PIN length is reached and the
    // user taps OK, or automatically at 8 digits. Shorter PINs use OK.
    if (entry.length == 8) _tryUnlock(state, l);
  }

  Future<void> _tryUnlock(AppState state, L l) async {
    if (verifyPin(entry, state.pinSalt, state.pinHash)) {
      unlockedPinHash.value = state.pinHash;
      return;
    }
    failures++;
    setState(() => entry = '');
    HapticFeedback.heavyImpact();
    if (failures >= 5) {
      setState(() => coolingDown = true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l.t(
              'অনেকবার ভুল PIN — ৩০ সেকেন্ড অপেক্ষা করুন।',
              'Too many wrong PINs — wait 30 seconds.'))));
      await Future<void>.delayed(const Duration(seconds: 30));
      if (mounted) {
        setState(() {
          coolingDown = false;
          failures = 0;
        });
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(l.t('ভুল PIN, আবার চেষ্টা করুন।',
              'Wrong PIN, try again.'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 56, color: emerald),
                const SizedBox(height: 12),
                Text('NOOR · নূর',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(l.t('PIN দিয়ে আনলক করুন', 'Enter your PIN to unlock')),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 8; i++)
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < entry.length
                              ? emerald
                              : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                          border: Border.all(
                              color: Theme.of(context).colorScheme.outline),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                for (final row in [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final d in row) _key(d, () => _digit(d, state, l)),
                    ],
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _key('⌫', () {
                      if (entry.isNotEmpty) {
                        setState(
                            () => entry = entry.substring(0, entry.length - 1));
                      }
                    }),
                    _key('0', () => _digit('0', state, l)),
                    _key('OK', () {
                      if (entry.length >= 4) _tryUnlock(state, l);
                    }, filled: true),
                  ],
                ),
                if (coolingDown) ...[
                  const SizedBox(height: 16),
                  const CircularProgressIndicator(),
                ],
                const SizedBox(height: 16),
                Text(
                  l.t('PIN ভুলে গেলে অ্যাপের ডেটা মুছে নতুন করে শুরু করতে হবে (সেটিংসের রিসেট লক অবস্থায় পাওয়া যায় না)।',
                      'If you forget the PIN, app data must be cleared to start over (reset is not available while locked).'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _key(String label, VoidCallback onTap, {bool filled = false}) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        width: 72,
        height: 56,
        child: filled
            ? FilledButton(
                style: FilledButton.styleFrom(backgroundColor: emerald),
                onPressed: onTap,
                child: Text(label, style: const TextStyle(fontSize: 17)),
              )
            : OutlinedButton(
                onPressed: onTap,
                child: Text(label, style: const TextStyle(fontSize: 19)),
              ),
      ),
    );
  }
}

/// Set / change / remove PIN dialog used from Settings.
/// Returns true when something changed.
Future<bool> showPinDialog(BuildContext context, WidgetRef ref) async {
  final state = ref.read(appStateProvider);
  final l = L(state.lang);
  final hasPin = state.pinHash != null;
  final currentC = TextEditingController();
  final newC = TextEditingController();
  final confirmC = TextEditingController();
  String? error;

  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text(hasPin
            ? l.t('PIN পরিবর্তন/মুছুন', 'Change / remove PIN')
            : l.t('অ্যাপ লক PIN সেট করুন', 'Set app-lock PIN')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.t(
                  '৪–৮ অঙ্কের PIN। PIN সংরক্ষিত হয় না — সল্টসহ হ্যাশ সংরক্ষিত হয়। বায়োমেট্রিক এখনো নেই।',
                  'A 4–8 digit PIN. The PIN is never stored — only a salted hash. Biometrics are not available yet.')),
              if (hasPin)
                TextField(
                  controller: currentC,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration:
                      InputDecoration(labelText: l.t('বর্তমান PIN', 'Current PIN')),
                ),
              TextField(
                controller: newC,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: hasPin
                        ? l.t('নতুন PIN (খালি রাখলে মুছবে)',
                            'New PIN (empty = remove)')
                        : l.t('নতুন PIN', 'New PIN')),
              ),
              TextField(
                controller: confirmC,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: l.t('নতুন PIN আবার লিখুন', 'Confirm new PIN')),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.t('বাতিল', 'Cancel'))),
          FilledButton(
            onPressed: () {
              if (hasPin &&
                  !verifyPin(currentC.text, state.pinSalt, state.pinHash)) {
                setLocal(() =>
                    error = l.t('বর্তমান PIN ভুল।', 'Current PIN is wrong.'));
                return;
              }
              if (newC.text.isEmpty && hasPin) {
                Navigator.pop(ctx, 'remove');
                return;
              }
              if (!isValidPin(newC.text)) {
                setLocal(() => error = l.t('PIN হতে হবে ৪–৮ অঙ্কের।',
                    'PIN must be 4–8 digits.'));
                return;
              }
              if (newC.text != confirmC.text) {
                setLocal(() => error =
                    l.t('দুটি PIN মিলছে না।', 'PINs do not match.'));
                return;
              }
              Navigator.pop(ctx, newC.text);
            },
            child: Text(l.t('সংরক্ষণ', 'Save')),
          ),
        ],
      ),
    ),
  );

  if (result == null) return false;
  final notifier = ref.read(appStateProvider.notifier);
  if (result == 'remove') {
    notifier.update(state.copyWith(pinHash: null, pinSalt: null));
    unlockedPinHash.value = null;
  } else {
    final salt = newPinSalt();
    final hash = hashPin(result, salt);
    notifier.update(state.copyWith(pinHash: hash, pinSalt: salt));
    unlockedPinHash.value = hash; // don't lock the user out immediately
  }
  return true;
}
