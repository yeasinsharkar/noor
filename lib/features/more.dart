import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../widgets/common.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = langOf(ref);
    final items = <(IconData, String, String, String)>[
      (Icons.search, 'সার্বজনীন অনুসন্ধান', 'Global Search', '/search'),
      (Icons.smart_toy_outlined, 'ইসলামিক সহায়ক (উৎসভিত্তিক)', 'Islamic Assistant (source-based)', '/assistant'),
      (Icons.menu_book_outlined, 'মুসহাফ-ধাঁচে পড়া', 'Mushaf-style Reading', '/mushaf'),
      (Icons.event_note_outlined, 'দৈনিক পরিকল্পনা ও জার্নাল', 'Daily Planner & Journals', '/planner'),
      (Icons.volunteer_activism_outlined, 'সদকা, কুরবানি ও অর্থ', 'Sadaqah, Qurbani & Finance', '/finance'),
      (Icons.family_restroom_outlined, 'শিশু ও পরিবার', 'Kids & Family', '/kids'),
      (Icons.wallpaper_outlined, 'ইসলামিক ওয়ালপেপার', 'Islamic Wallpapers', '/wallpapers'),
      (Icons.mosque_outlined, 'নিকটবর্তী মসজিদ ও হালাল খাবার', 'Nearby Mosques & Halal Food', '/mosque'),
      (Icons.book_outlined, 'গল্পের জগৎ', 'Story Mode', '/stories'),
      (Icons.school, 'সালাত ও আমল একাডেমি', 'Salah Academy', '/salah'),
      (Icons.bookmark_added_outlined, 'সূরা মুখস্থ', 'Surah Memorization', '/memorize'),
      (Icons.volunteer_activism, 'দোয়া ও আযকার', 'Dua & Azkar', '/dua'),
      (Icons.format_quote, 'হাদীস', 'Hadith', '/hadith'),
      (Icons.star_outline, 'আসমাউল হুসনা', 'Asma ul Husna', '/asma'),
      (Icons.calendar_month_outlined, 'ইসলামিক ক্যালেন্ডার', 'Islamic Calendar', '/calendar'),
      (Icons.nightlight_outlined, 'রমজান ও রোজা', 'Ramadan & Fasting', '/ramadan'),
      (Icons.flight_takeoff_outlined, 'হজ ও উমরা', 'Hajj & Umrah', '/hajj'),
      (Icons.translate_outlined, 'আরবি শিক্ষা', 'Arabic Learning', '/arabic'),
      (Icons.calculate_outlined, 'যাকাত ক্যালকুলেটর', 'Zakat Calculator', '/zakat'),
      (Icons.check_circle_outline, 'ইবাদত ট্র্যাকার', 'Worship Tracker', '/tracker'),
      (Icons.quiz_outlined, 'ইসলামিক কুইজ', 'Islamic Quiz', '/quiz'),
      (Icons.auto_stories_outlined, 'ইসলামিক জ্ঞান', 'Islamic Knowledge', '/knowledge'),
      (Icons.settings_outlined, 'সেটিংস', 'Settings', '/settings'),
      (Icons.map_outlined, 'রোডম্যাপ (পরবর্তী ধাপ)', 'Roadmap (next phases)', '/roadmap'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.t('সব ফিচার', 'All Features'))),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          for (final item in items)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: emerald.withValues(alpha: 0.12),
                  child: Icon(item.$1, color: emerald),
                ),
                title: Text(l.t(item.$2, item.$3)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => context.push(item.$4),
              ),
            ),
        ],
      ),
    );
  }
}

/// Honest roadmap: what is working now vs planned phases.
/// Nothing here is a fake button — this screen is information only.
class RoadmapScreen extends ConsumerWidget {
  const RoadmapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = langOf(ref);
    final phases = <(String, String, bool)>[
      ('ধাপ ১–২ (এখন): আর্কিটেকচার, অনবোর্ডিং, হোম, সম্পূর্ণ কুরআন (আরবি+বাংলা+ইংরেজি), সালাতের সময়, কিবলা',
       'Phase 1–2 (now): architecture, onboarding, home, full Quran (AR+BN+EN), prayer times, Qibla', true),
      ('ধাপ ৩ (এখন): সালাত একাডেমি, সূরা মুখস্থ, দোয়া, তাসবীহ',
       'Phase 3 (now): Salah Academy, memorization, dua, tasbih', true),
      ('ধাপ ৪ (আংশিক): হাদীস প্রারম্ভিক সংকলন, ৯৯ নাম, জ্ঞান, কুইজ — পূর্ণ ছয় কিতাব পরে',
       'Phase 4 (partial): starter hadith, 99 Names, knowledge, quiz — full six books later', true),
      ('ধাপ ৫ (এখন): হিজরি ক্যালেন্ডার, যাকাত, রমজান/রোজা, হজ ও উমরা গাইড + চেকলিস্ট',
       'Phase 5 (now): Hijri calendar, zakat, Ramadan/fasting, Hajj & Umrah guide + checklists', true),
      ('ধাপ ৬ (আংশিক): ট্র্যাকার, আরবি শিক্ষা (বর্ণমালা/শব্দ/কুইজ), কুরআন অডিও (অনলাইন স্ট্রিমিং)',
       'Phase 6 (partial): tracker, Arabic learning (alphabet/vocab/quiz), Quran audio (online streaming)', true),
      ('এখন: সালাতের নোটিফিকেশন (Android/iOS), দোয়া ৪৪+, হাদীস ৪৮',
       'Now: prayer notifications (Android/iOS), 44+ duas, 48 hadith', true),
      ('এখন (v0.3.0): GPS অবস্থান, লাইভ কিবলা কম্পাস, সার্বজনীন অনুসন্ধান, গল্পের জগৎ, অ্যাপ লক PIN, আযকার/জুমা স্মরণ, অফলাইন অডিও ক্যাশ, তাফসীর (আল-মুয়াসসার: ফাতিহা + শেষ ১০ সূরা), কুইজের বিভাগ/স্তর',
       'Now (v0.3.0): GPS location, live Qibla compass, global search, Story Mode, app-lock PIN, azkar/Friday reminders, offline audio cache, tafsir (al-Muyassar: Al-Fatihah + last 10 surahs), quiz categories/levels', true),
      ('এখন (v0.4.0): শব্দে-শব্দে (ফাতিহা + ৩০তম পারা), মুসহাফ-ধাঁচে পাঠ, উৎসভিত্তিক সহায়ক, স্মার্ট পরিকল্পনা/জার্নাল, সদকা ট্র্যাকার/কুরবানি/মীরাস শিক্ষা, শিশু ও পরিবার মোড, ওয়ালপেপার, নিকটবর্তী মসজিদ (অনলাইন/OSM)',
       'Now (v0.4.0): word-by-word (Al-Fatihah + Juz 30), mushaf-style reading, source-based assistant, smart planner/journals, sadaqah tracker/qurbani/inheritance education, Kids & Family mode, wallpapers, nearby mosques (online/OSM)', true),
      ('পরবর্তী: তাজউইদ রঙ, পূর্ণ শব্দে-শব্দে ও তাফসীর (বাংলা/ইংরেজি), হুবহু মুসহাফ পৃষ্ঠা',
       'Next: tajweed colors, full word-by-word & BN/EN tafsir, exact mushaf pages', false),
      ('পরবর্তী: কমিউনিটি, পরিবার অ্যাকাউন্ট, ক্লাউড সিঙ্ক, বায়োমেট্রিক আনলক, উইজেট, অ্যাডমিন প্যানেল',
       'Later: community, family accounts, cloud sync, biometric unlock, widgets, admin panel', false),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.t('রোডম্যাপ', 'Roadmap'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BiText(
              l,
              'যা তৈরি, তা সত্যিই কাজ করে। যা তৈরি নয়, তা এখানে স্পষ্টভাবে লেখা — কোনো ভুয়া বাটন নেই।',
              'What is built really works. What is not built is listed honestly here — no fake buttons.'),
          const SizedBox(height: 12),
          for (final p in phases)
            Card(
              child: ListTile(
                leading: Icon(
                  p.$3 ? Icons.check_circle : Icons.schedule,
                  color: p.$3 ? emerald : gold,
                ),
                title: BiText(l, p.$1, p.$2),
              ),
            ),
        ],
      ),
    );
  }
}
