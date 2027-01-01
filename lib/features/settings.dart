import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter/foundation.dart';

import '../core/audio_cache.dart';
import '../core/l10n.dart';
import '../core/notifications.dart';
import '../core/prayer_calc.dart';
import '../core/store.dart';
import '../widgets/common.dart';
import 'app_lock.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    void upd(AppState s) => ref.read(appStateProvider.notifier).update(s);

    return Scaffold(
      appBar: AppBar(title: Text(l.t('সেটিংস', 'Settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionTitle(l.t('ভাষা', 'Language')),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('বাংলা + English'),
                selected: state.lang == 'both',
                onSelected: (_) => upd(state.copyWith(lang: 'both')),
              ),
              ChoiceChip(
                label: const Text('শুধু বাংলা'),
                selected: state.lang == 'bn',
                onSelected: (_) => upd(state.copyWith(lang: 'bn')),
              ),
              ChoiceChip(
                label: const Text('English only'),
                selected: state.lang == 'en',
                onSelected: (_) => upd(state.copyWith(lang: 'en')),
              ),
            ],
          ),
          SectionTitle(l.t('থিম', 'Theme')),
          Wrap(
            spacing: 8,
            children: [
              for (final (id, bn, en) in [
                ('system', 'সিস্টেম', 'System'),
                ('light', 'হালকা', 'Light'),
                ('dark', 'গাঢ় (রাত)', 'Dark (night)'),
              ])
                ChoiceChip(
                  label: Text(l.t(bn, en)),
                  selected: state.themeMode == id,
                  onSelected: (_) => upd(state.copyWith(themeMode: id)),
                ),
            ],
          ),
          SectionTitle(l.t('সালাত হিসাব পদ্ধতি', 'Prayer calculation method')),
          for (final m in calcMethods)
            RadioListTile<String>(
              title: Text(l.t(m.nameBn, m.nameEn)),
              subtitle: Text(
                  'Fajr ${m.fajrAngle}° · Isha ${m.ishaMinutes > 0 ? '${m.ishaMinutes} min' : '${m.ishaAngle}°'}'),
              value: m.id,
              // ignore: deprecated_member_use
              groupValue: state.methodId,
              // ignore: deprecated_member_use
              onChanged: (v) => upd(state.copyWith(methodId: v)),
            ),
          SectionTitle(l.t('আসরের মাযহাব', 'Asr madhab')),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(l.t('হানাফী', 'Hanafi')),
                selected: state.madhab == 'hanafi',
                onSelected: (_) => upd(state.copyWith(madhab: 'hanafi')),
              ),
              ChoiceChip(
                label: Text(l.t('শাফেয়ী/মালিকী/হাম্বলী', "Shafi'i/Maliki/Hanbali")),
                selected: state.madhab == 'shafi',
                onSelected: (_) => upd(state.copyWith(madhab: 'shafi')),
              ),
            ],
          ),
          SectionTitle(l.t('সময় সমন্বয় (মিনিট)', 'Time adjustments (minutes)')),
          for (final (key, bn, en) in [
            ('fajr', 'ফজর', 'Fajr'),
            ('sunrise', 'সূর্যোদয়', 'Sunrise'),
            ('dhuhr', 'যোহর', 'Dhuhr'),
            ('asr', 'আসর', 'Asr'),
            ('maghrib', 'মাগরিব', 'Maghrib'),
            ('isha', 'ইশা', 'Isha'),
          ])
            ListTile(
              title: Text(l.t(bn, en)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: () => upd(state.copyWith(adjustments: {
                      ...state.adjustments,
                      key: (state.adjustments[key] ?? 0) - 1
                    })),
                  ),
                  Text('${state.adjustments[key] ?? 0}'),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () => upd(state.copyWith(adjustments: {
                      ...state.adjustments,
                      key: (state.adjustments[key] ?? 0) + 1
                    })),
                  ),
                ],
              ),
            ),
          SectionTitle(l.t('আরবি ফন্ট আকার', 'Arabic font size')),
          Slider(
            value: state.arabicFont,
            min: 18,
            max: 44,
            divisions: 13,
            label: state.arabicFont.round().toString(),
            onChanged: (v) => upd(state.copyWith(arabicFont: v)),
          ),

          SectionTitle(l.t('সালাতের নোটিফিকেশন', 'Prayer notifications')),
          if (kIsWeb)
            ListTile(
              leading: const Icon(Icons.notifications_off_outlined),
              title: Text(l.t('ওয়েবে নোটিফিকেশন নেই',
                  'Notifications are not available on web')),
              subtitle: Text(l.t(
                  'হোম স্ক্রিনের লাইভ কাউন্টডাউনই ওয়েবের স্মরণ। Android/iOS অ্যাপে নোটিফিকেশন চালু করা যাবে।',
                  'The live countdown on Home is the web reminder. Enable notifications in the Android/iOS app.')),
            )
          else ...[
            SwitchListTile(
              title: Text(l.t('সালাতের স্মরণ চালু করুন',
                  'Enable prayer reminders')),
              subtitle: Text(l.t(
                  'পরবর্তী ৭ দিনের সালাতের সময় অনুযায়ী (অফলাইন হিসাব)। ডিভাইসের টাইমজোন অবস্থানের সাথে মিলিয়ে রাখুন।',
                  'For the next 7 days from the offline calculation. Keep the device timezone matched to your location.')),
              value: state.notifEnabled,
              onChanged: (v) async {
                final next = state.copyWith(notifEnabled: v);
                upd(next);
                if (v) {
                  final granted =
                      await PrayerNotifications.requestPermissions();
                  final (result, count) =
                      await PrayerNotifications.reschedule(next);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(granted &&
                                result == NotifResult.scheduled
                            ? l.t('$countটি স্মরণ সেট হয়েছে (৭ দিন)',
                                '$count reminders set (7 days)')
                            : l.t(
                                'নোটিফিকেশনের অনুমতি দেওয়া হয়নি — সিস্টেম সেটিংসে অনুমতি দিন।',
                                'Notification permission not granted — allow it in system settings.'))));
                  }
                } else {
                  await PrayerNotifications.reschedule(next);
                }
              },
            ),
            if (state.notifEnabled) ...[
              for (final (key, bn, en) in [
                ('fajr', 'ফজর', 'Fajr'),
                ('dhuhr', 'যোহর', 'Dhuhr'),
                ('asr', 'আসর', 'Asr'),
                ('maghrib', 'মাগরিব', 'Maghrib'),
                ('isha', 'ইশা', 'Isha'),
              ])
                SwitchListTile(
                  title: Text(l.t(bn, en)),
                  value: state.notifPrayers[key] == true,
                  onChanged: (v) async {
                    final next = state.copyWith(notifPrayers: {
                      ...state.notifPrayers,
                      key: v,
                    });
                    upd(next);
                    await PrayerNotifications.reschedule(next);
                  },
                ),
              ListTile(
                title: Text(l.t('কত মিনিট আগে স্মরণ করবে',
                    'Remind minutes before prayer')),
                subtitle: Wrap(
                  spacing: 8,
                  children: [
                    for (final m in [0, 5, 10, 15, 30])
                      ChoiceChip(
                        label: Text(m == 0
                            ? l.t('ওয়াক্তে', 'At time')
                            : '$m ${l.t('মিনিট', 'min')}'),
                        selected: state.notifMinutes == m,
                        onSelected: (_) async {
                          final next = state.copyWith(notifMinutes: m);
                          upd(next);
                          await PrayerNotifications.reschedule(next);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ],

          SectionTitle(l.t('আযকার ও জুমার স্মরণ', 'Azkar & Friday reminders')),
          if (kIsWeb)
            ListTile(
              leading: const Icon(Icons.notifications_off_outlined),
              title: Text(l.t('ওয়েবে নোটিফিকেশন নেই',
                  'Notifications are not available on web')),
              subtitle: Text(l.t(
                  'Android/iOS অ্যাপে সকাল-সন্ধ্যার আযকার ও জুমার স্মরণ চালু করা যাবে।',
                  'Enable morning/evening azkar and Friday reminders in the Android/iOS app.')),
            )
          else ...[
            SwitchListTile(
              title: Text(l.t('সকালের আযকার', 'Morning azkar')),
              subtitle: Text(state.azkarMorningTime),
              value: state.azkarMorningEnabled,
              onChanged: (v) async {
                final next = state.copyWith(azkarMorningEnabled: v);
                upd(next);
                if (v) await PrayerNotifications.requestPermissions();
                await PrayerNotifications.reschedule(next);
              },
            ),
            if (state.azkarMorningEnabled)
              ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(l.t('সকালের সময় বদলান', 'Change morning time')),
                trailing: Text(state.azkarMorningTime),
                onTap: () async {
                  final picked = await _pickTime(
                      context, state.azkarMorningTime);
                  if (picked != null) {
                    final next =
                        state.copyWith(azkarMorningTime: picked);
                    upd(next);
                    await PrayerNotifications.reschedule(next);
                  }
                },
              ),
            SwitchListTile(
              title: Text(l.t('সন্ধ্যার আযকার', 'Evening azkar')),
              subtitle: Text(state.azkarEveningTime),
              value: state.azkarEveningEnabled,
              onChanged: (v) async {
                final next = state.copyWith(azkarEveningEnabled: v);
                upd(next);
                if (v) await PrayerNotifications.requestPermissions();
                await PrayerNotifications.reschedule(next);
              },
            ),
            if (state.azkarEveningEnabled)
              ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(l.t('সন্ধ্যার সময় বদলান', 'Change evening time')),
                trailing: Text(state.azkarEveningTime),
                onTap: () async {
                  final picked = await _pickTime(
                      context, state.azkarEveningTime);
                  if (picked != null) {
                    final next =
                        state.copyWith(azkarEveningTime: picked);
                    upd(next);
                    await PrayerNotifications.reschedule(next);
                  }
                },
              ),
            SwitchListTile(
              title: Text(l.t('জুমার স্মরণ (শুক্রবার সকাল ৯টা)',
                  "Friday reminder (Fri 9:00 AM)")),
              subtitle: Text(l.t('সূরা কাহাফ ও দরূদের স্মরণ',
                  'Reminder for Surah Al-Kahf and salawat')),
              value: state.fridayReminder,
              onChanged: (v) async {
                final next = state.copyWith(fridayReminder: v);
                upd(next);
                if (v) await PrayerNotifications.requestPermissions();
                await PrayerNotifications.reschedule(next);
              },
            ),
          ],
          SectionTitle(l.t('অ্যাপ লক', 'App lock')),
          ListTile(
            leading: Icon(state.pinHash != null
                ? Icons.lock
                : Icons.lock_open_outlined),
            title: Text(state.pinHash != null
                ? l.t('PIN লক চালু আছে', 'PIN lock is on')
                : l.t('PIN লক চালু করুন', 'Turn on PIN lock')),
            subtitle: Text(l.t(
                '৪–৮ অঙ্কের PIN, সল্টসহ হ্যাশে সংরক্ষিত। বায়োমেট্রিক এখনো নেই।',
                '4–8 digit PIN stored as a salted hash. Biometrics not yet available.')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => showPinDialog(context, ref),
          ),
          SectionTitle(l.t('অফলাইন অডিও', 'Offline audio')),
          if (!audioCacheSupported)
            ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(l.t('ওয়েবে ডাউনলোড নেই',
                  'Downloads not available on web')),
              subtitle: Text(l.t('ওয়েবে শুধু অনলাইন স্ট্রিমিং চলে।',
                  'On web, recitation streams online only.')),
            )
          else
            FutureBuilder<int>(
              future: AudioCache.cacheSizeBytes(),
              builder: (context, snap) {
                final bytes = snap.data ?? 0;
                return Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.download_done_outlined),
                      title: Text(
                          '${l.t('ডাউনলোড করা সূরা', 'Downloaded surahs')}: ${state.downloadedSurahs.length}'),
                      subtitle: Text(
                          '${l.t('ক্যাশের আকার', 'Cache size')}: ${AudioCache.formatBytes(bytes)}'),
                    ),
                    if (bytes > 0 || state.downloadedSurahs.isNotEmpty)
                      ListTile(
                        leading:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        title: Text(l.t('অডিও ক্যাশ মুছুন', 'Clear audio cache')),
                        onTap: () async {
                          await AudioCache.clearCache();
                          upd(state.copyWith(downloadedSurahs: {}));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(l.t('ক্যাশ মোছা হয়েছে',
                                        'Audio cache cleared'))));
                          }
                        },
                      ),
                  ],
                );
              },
            ),
          SectionTitle(l.t('ডেটা', 'Data')),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: Text(l.t('ডেটা এক্সপোর্ট (JSON)', 'Export data (JSON)')),
            subtitle: Text(l.t('ক্লিপবোর্ডে কপি হবে', 'Copies to clipboard')),
            onTap: () async {
              await Clipboard.setData(ClipboardData(
                  text: ref.read(appStateProvider.notifier).exportJson()));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content:
                        Text(l.t('কপি হয়েছে', 'Copied to clipboard'))));
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: Text(l.t('সব ডেটা মুছুন', 'Reset all data')),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(l.t('নিশ্চিত?', 'Are you sure?')),
                  content: Text(l.t(
                      'বুকমার্ক, ট্র্যাকার ও সেটিংস মুছে যাবে।',
                      'Bookmarks, tracker and settings will be erased.')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l.t('বাতিল', 'Cancel'))),
                    FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l.t('মুছুন', 'Reset'))),
                  ],
                ),
              );
              if (ok == true) {
                await ref.read(appStateProvider.notifier).resetAll();
              }
            },
          ),
          SectionTitle(l.t('সম্পর্কে', 'About')),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('NOOR · নূর v0.3.0'),
            subtitle: Text(l.t(
                'আপনার সম্পূর্ণ ইসলামিক সঙ্গী — অফলাইন-প্রথম, বাংলা + English।',
                'Your Complete Islamic Companion — offline-first, Bangla + English.')),
          ),
          ListTile(
            leading: const Icon(Icons.source_outlined),
            title: Text(l.t('কন্টেন্টের উৎস', 'Content sources')),
            subtitle: Text(l.t(
                'কুরআন: Tanzil/AlQuran Cloud (উসমানী), অনুবাদ মুহিউদ্দীন খান ও সহীহ ইন্টারন্যাশনাল। হাদীস: যাচাইকৃত সংকলন, প্রতিটিতে রেফারেন্স ও গ্রেড। বিস্তারিত docs/CONTENT_SOURCES.md',
                'Quran: Tanzil/AlQuran Cloud (Uthmani); translations Muhiuddin Khan & Saheeh International. Hadith: verified collection with reference and grade each. Details in docs/CONTENT_SOURCES.md')),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: Text(l.t('রোডম্যাপ', 'Roadmap')),
            subtitle: Text(l.t('কোন ধাপে কী আসবে', 'What comes in which phase')),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () => context.push('/roadmap'),
          ),
        ],
      ),
    );
  }
}


Future<String?> _pickTime(BuildContext context, String current) async {
  final parts = current.split(':');
  final initial = TimeOfDay(
    hour: int.tryParse(parts.first) ?? 6,
    minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
  );
  final picked = await showTimePicker(context: context, initialTime: initial);
  if (picked == null) return null;
  return '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
}
