import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/hijri.dart';
import '../core/notifications.dart';
import '../core/l10n.dart';
import '../core/prayer_calc.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _State();
}

class _State extends ConsumerState<HomeScreen> {
  Timer? _timer;
  DateTime now = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Refresh the rolling 7-day prayer reminders whenever the app opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = ref.read(appStateProvider);
      if (s.notifEnabled || s.azkarMorningEnabled || s.azkarEveningEnabled || s.fridayReminder) {
        PrayerNotifications.reschedule(s);
      }
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final l = L(state.lang);
    final hijri = gregorianToHijri(now);
    final times = computePrayerTimes(
      date: now,
      lat: state.lat,
      lng: state.lng,
      tzOffsetHours: state.tzOffset,
      method: methodById(state.methodId),
      asrFactor: state.madhab == 'hanafi' ? 2 : 1,
      adjustments: state.adjustments,
    );
    final prayers = times.ordered.where((p) => p.$2 != 'Sunrise').toList();
    var next = prayers.firstWhere((p) => p.$3.isAfter(now),
        orElse: () => prayers.first);
    var nextTime = next.$3;
    if (!nextTime.isAfter(now)) {
      // Tomorrow's Fajr
      final tmr = computePrayerTimes(
        date: now.add(const Duration(days: 1)),
        lat: state.lat,
        lng: state.lng,
        tzOffsetHours: state.tzOffset,
        method: methodById(state.methodId),
        asrFactor: state.madhab == 'hanafi' ? 2 : 1,
        adjustments: state.adjustments,
      );
      next = ('ফজর', 'Fajr', tmr.fajr);
      nextTime = tmr.fajr;
    }
    final diff = nextTime.difference(now);
    final countdown =
        '${diff.inHours.toString().padLeft(2, '0')}:${(diff.inMinutes % 60).toString().padLeft(2, '0')}:${(diff.inSeconds % 60).toString().padLeft(2, '0')}';

    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    final today = (state.tracker[dateKey(now)] as Map?) ?? const {};
    final donePrayers =
        ((today['prayers'] as List?) ?? const []).where((e) => e == true).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('نُور  NOOR'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: l.t('অনুসন্ধান', 'Search'),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l.t('সেটিংস', 'Settings'),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: DataGate(builder: (data) {
        // Daily ayah: deterministic rotation through a curated set of
        // well-known references, text from the verified dataset.
        const dailyRefs = [
          (2, 152), (2, 286), (3, 139), (13, 28), (14, 7), (40, 60),
          (65, 3), (94, 5), (94, 6), (2, 255), (3, 160), (8, 46),
          (29, 69), (39, 53), (55, 13), (2, 201), (20, 114), (112, 1),
        ];
        final ref_ = dailyRefs[dayOfYear % dailyRefs.length];
        final ayah = data.ayahAt(ref_.$1, ref_.$2);
        final hadith =
            data.hadith.isEmpty ? null : data.hadith[dayOfYear % data.hadith.length];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: emerald,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.both
                          ? '${hijri.formatBn()} · ${hijri.formatEn()}'
                          : (l.mode == 'bn'
                              ? hijri.formatBn()
                              : hijri.formatEn()),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${now.day}/${now.month}/${now.year} · ${state.locationName}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 14),
                    Text(l.t('পরবর্তী সালাত', 'Next prayer'),
                        style: const TextStyle(color: Colors.white70)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(l.t(next.$1, next.$2),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(width: 12),
                        Text('${fmtTime(nextTime)}  ·  -$countdown',
                            style: const TextStyle(
                                color: gold,
                                fontSize: 17,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      children: [
                        for (final p in times.ordered)
                          Text('${l.t(p.$1, p.$2)} ${fmtTime(p.$3)}',
                              style: TextStyle(
                                  color: p.$2 == next.$2
                                      ? gold
                                      : Colors.white,
                                  fontWeight: p.$2 == next.$2
                                      ? FontWeight.bold
                                      : FontWeight.normal)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (state.lastRead != null) ...[
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bookmark, color: emerald),
                  title: Text(l.t('পড়া চালিয়ে যান', 'Continue reading')),
                  subtitle: Text(
                      '${l.t('সূরা', 'Surah')} ${state.lastRead!.split(':')[0]} · ${l.t('আয়াত', 'Ayah')} ${state.lastRead!.split(':')[1]}'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () =>
                      context.push('/quran/${state.lastRead!.split(':')[0]}'),
                ),
              ),
            ],
            SectionTitle(l.t('আজকের অগ্রগতি', "Today's worship")),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${l.t('সালাত', 'Prayers')}: $donePrayers/5 · ${l.t('কুরআন পৃষ্ঠা', 'Quran pages')}: ${today['quranPages'] ?? 0} · ${l.t('যিকির', 'Dhikr')}: ${state.dhikrDate == dateKey(now) ? state.dhikrToday.values.fold(0, (a, b) => a + b) : 0}'),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                        value: donePrayers / 5, minHeight: 8),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.push('/tracker'),
                      child: Text(l.t('ট্র্যাকার খুলুন', 'Open tracker')),
                    ),
                  ],
                ),
              ),
            ),
            SectionTitle(l.t('দ্রুত প্রবেশ', 'Quick access')),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _quick(context, Icons.menu_book, l.t('কুরআন', 'Quran'), '/quran'),
                _quick(context, Icons.mosque, l.t('সালাত', 'Prayer'), '/prayer'),
                _quick(context, Icons.school, l.t('সালাত শিক্ষা', 'Salah'), '/salah'),
                _quick(context, Icons.volunteer_activism, l.t('দোয়া', 'Dua'), '/dua'),
                _quick(context, Icons.fingerprint, l.t('তাসবীহ', 'Tasbih'), '/dhikr'),
                _quick(context, Icons.format_quote, l.t('হাদীস', 'Hadith'), '/hadith'),
                _quick(context, Icons.star, l.t('৯৯ নাম', '99 Names'), '/asma'),
                _quick(context, Icons.explore, l.t('কিবলা', 'Qibla'), '/prayer'),
                _quick(context, Icons.nightlight_outlined, l.t('রমজান', 'Ramadan'), '/ramadan'),
                _quick(context, Icons.flight_takeoff_outlined, l.t('হজ ও উমরা', 'Hajj'), '/hajj'),
                _quick(context, Icons.translate_outlined, l.t('আরবি শিক্ষা', 'Arabic'), '/arabic'),
                _quick(context, Icons.calendar_month_outlined, l.t('ক্যালেন্ডার', 'Calendar'), '/calendar'),
                _quick(context, Icons.search, l.t('অনুসন্ধান', 'Search'), '/search'),
                _quick(context, Icons.book_outlined, l.t('গল্প', 'Stories'), '/stories'),
                _quick(context, Icons.quiz_outlined, l.t('কুইজ', 'Quiz'), '/quiz'),
                _quick(context, Icons.check_circle_outline, l.t('ট্র্যাকার', 'Tracker'), '/tracker'),
                _quick(context, Icons.smart_toy_outlined, l.t('সহায়ক', 'Assistant'), '/assistant'),
                _quick(context, Icons.event_note_outlined, l.t('পরিকল্পনা', 'Planner'), '/planner'),
                _quick(context, Icons.family_restroom_outlined, l.t('শিশু ও পরিবার', 'Kids & Family'), '/kids'),
                _quick(context, Icons.mosque_outlined, l.t('মসজিদ খুঁজুন', 'Find Mosque'), '/mosque'),
              ],
            ),
            if (ayah != null) ...[
              SectionTitle(l.t('আজকের আয়াত', "Today's ayah")),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ArabicText(ayah.ar, fontSize: state.arabicFont),
                      const SizedBox(height: 8),
                      BiText(l, ayah.bn, ayah.en),
                      const SizedBox(height: 6),
                      Text('📖 ${l.t('সূরা', 'Surah')} ${ref_.$1}:${ref_.$2}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
            if (hadith != null) ...[
              SectionTitle(l.t('আজকের হাদীস', "Today's hadith")),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BiText(l, (hadith['bn'] as String).isEmpty
                          ? hadith['en'] as String
                          : hadith['bn'] as String, hadith['en'] as String),
                      const SizedBox(height: 6),
                      Text(
                          '📚 ${hadith['collection']} ${hadith['number']} · ${hadith['grade']}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              l.t('হিজরি তারিখ হিসাবভিত্তিক (তাবুলার); চাঁদ দেখার উপর ভিত্তি করে একদিন পার্থক্য হতে পারে।',
                  'Hijri date is tabular/calculated; moon sighting may differ by one day.'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        );
      }),
    );
  }

  Widget _quick(BuildContext context, IconData icon, String label, String path) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => path == '/quran' || path == '/prayer' || path == '/dhikr'
          ? context.go(path)
          : context.push(path),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
              backgroundColor: emerald.withValues(alpha: 0.12),
              child: Icon(icon, color: emerald)),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5),
              maxLines: 2),
        ],
      ),
    );
  }
}
