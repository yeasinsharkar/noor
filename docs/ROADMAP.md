# NOOR — Roadmap & Honest Module Status

Status key: ✅ working in v0.4.0 · 🟡 partial · ⏳ planned (in-app
Roadmap screen lists these; no fake buttons anywhere).

| # | Module (master prompt) | Status | Notes / next step |
|---|---|---|---|
| 1 | Home Dashboard | ✅ | Dates, countdown, daily ayah/hadith, progress, quick access, continue reading. Customizable dashboard later. |
| 2 | Complete Al-Quran | 🟡 | Full 114 surahs AR+BN+EN offline, search, Juz filter, bookmarks, last-read, font/night mode, memorization, ayah audio streaming + **per-surah offline download cache**, **tafsir al-Muyassar (Arabic) for Al-Fatihah + last 10 surahs**. **word-by-word (Al-Fatihah + Juz 30, AR/translit/BN/EN)**, **mushaf-style continuous reading**. Next: full/BN-EN tafsir, tajweed colors, full word-by-word, exact Madani page view, BN pronunciation. |
| 3 | Prayer & Salah | 🟡 | Offline calc, 10 methods, madhab, presets+manual+**GPS location**, adjustments, sunrise/sunset, prayer notifications (7-day, per-prayer, minutes-before; Android/iOS). Next: prayer calendar/history, azan sound choice. |
| 4 | Salah & Amal Academy | 🟡 | 13 lessons with Arabic/pronunciation/meaning/refs, fard-wajib-sunnah, madhab notes, progress, quiz link. Next: audio pronunciation, illustrations, practice mode, ghusl detail. |
| 5 | Surah Memorization | 🟡 | Short-surah list, ayah reader, bookmark progress. Next: repeat/audio, revision reminders, hifz tracker. |
| 6 | Dua & Azkar | 🟡 | **44 duas**, 18 categories, refs (Quranic duas resolved from verified dataset). Next: audio, more azkar. |
| 7 | Dhikr & Tasbih | ✅ | Counter, targets, custom, history (today), haptics, refs. Reminders later. |
| 8 | Hadith Collection | 🟡 | **48 verified hadith** (Bukhari/Tirmidhi/Abu Dawud/Nasa'i/Ibn Majah, weak grades excluded), grading, search, favorites, daily hadith. Next: full six books with licensed/verified dataset + standard numbering (incl. Sahih Muslim). |
| 9 | Asma ul Husna | ✅ | 99 names AR/translit/BN/EN, search, favorites. Audio/quiz later. |
| 10 | Islamic Knowledge | 🟡 | **10 articles** (pillars, iman, aqeedah, fasting, zakat, hajj, seerah, prophets, sahabah, history timeline). Next: Q&A, deeper history. |
| 11 | Learning Academy | 🟡 | Arabic starter + **Kids & Family mode** (stories/alphabet/short surahs/quiz). Next: structured courses, tajweed. |
| 12 | Islamic Quiz | 🟡 | **48 Q&A, 6 categories (Quran/Hadith/Salah/Dua/Prophets/History) × easy/medium/hard**, score + history with category/level. Next: daily/weekly, more questions. |
| 13 | Islamic Calendar | ✅ | Hijri month view (tabular, labelled), events, converter. Event reminders later. |
| 14 | Ramadan & Fasting | 🟡 | **Countdown, suhoor/iftar, fasting tracker, Laylatul Qadr nights, iftar/Qadr duas, tarawih/Eid articles.** Next: Ramadan calendar view, good-deeds tracker. |
| 15 | Zakat & Finance | 🟡 | Calculator + **sadaqah/charity tracker, Qurbani planner checklist, inheritance education (no fatwa calc)**. Next: zakat records. |
| 16 | Hajj & Umrah | 🟡 | **13-step guide with references + persisted preparation/travel checklist.** Next: dua per rite, maps. |
| 17 | Qibla & Travel | 🟡 | Correct bearing + **live magnetometer compass dial** (calibration hint, magnetic-north note, static fallback), travel dua, manual/preset/**GPS location**. **nearby mosque + halal food finder (online, OpenStreetMap/Overpass)**. Next: declination correction, directions. |
| 18 | Worship Tracker | ✅ | Prayers, Quran pages, fasting, amal, 7-day view, **weekly report, Good Deeds + Gratitude journals**. Next: monthly reports. |
| 19 | AI Assistant | 🟡 | **Offline source-based assistant**: retrieval over bundled verified sources, cited answers, honest not-found, not-a-mufti disclaimer. No LLM. Next: voice input, more sources. |
| 20 | Smart Lifestyle | 🟡 | Daily progress + amal + **prayer-block smart planner + journals + weekly report**. Next: challenges. |
| 21 | Audio & Media | 🟡 | Quran ayah streaming player + **offline per-surah download cache** (device storage, cache size/clear; web streaming-only). Next: dua/dhikr audio, lectures (licensed only). |
| 22 | Family & Community | 🟡 | **Kids & Family mode** (big cards, parent PIN gate, family prayer reminder note). No accounts/community yet. |
| 23 | Knowledge Graph | 🟡 | **Global search across Quran/hadith/dua/99 Names/knowledge/stories** (offline, grouped, navigable). **assistant retrieval reuses this ranking with citations**. Next: related-ayah/hadith cross-references, topic graph. |
| 24 | Story Mode | 🟡 | **12 verified stories** (8 prophets, 3 sahabah, 1 children) BN+EN with references + authenticity notes, reading progress, quiz link. Next: more stories, audio, illustrations. |
| 25 | Arabic Learning | 🟡 | **Starter: 28 letters, 30 vocab flashcards with persisted progress, quiz.** Next: grammar, Quranic Arabic, listening/speaking. |
| 26 | Personalization | 🟡 | Themes, language, fonts, **generated Islamic wallpapers (verified ayah/dua, PNG save; web preview-only)**. Widgets/Hindi/Urdu later. |
| 27 | Notifications | 🟡 | Prayer reminders + **morning/evening azkar at user-chosen times + Friday reminder** (flutter_local_notifications, exact-alarm with inexact fallback, boot receiver). Web: in-app countdown only. Next: daily ayah/hadith reminders. |
| 28 | Offline & Data | ✅ | Fully offline core; JSON export/reset. Cloud backup/sync later (Supabase optional). |
| 29 | Security & Accessibility | 🟡 | Adjustable fonts, RTL Arabic, **PIN app lock** (salted iterated SHA-256, re-lock after 30s background, wrong-PIN cooldown; PIN never stored/exported). Next: biometric unlock (local_auth not added — needs FragmentActivity/device testing), secure-storage migration, screen-reader audit. |
| 30 | Admin & CMS | ⏳ | Content verification workflow first (scholarly review). |

## Release gates before any public/store release

1. Qualified scholarly review of all religious content.
2. Re-confirm translation/dataset licensing for commercial use
   (see CONTENT_SOURCES.md).
3. APK/AAB build on a machine where Gradle daemon IPC is allowed
   (this sandbox blocks direct TCP — see TESTING.md), then on-device
   testing (low/mid-range Android), accessibility pass.
4. Privacy policy, store listing, signing key — only with Arafat's
   explicit approval. Nothing is published from this build.
