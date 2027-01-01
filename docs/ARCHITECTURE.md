# NOOR (নূর) — Technical Architecture

**Tagline:** Your Complete Islamic Companion
**Framework:** Flutter (Android-first, scalable to iOS/Web)
**Version:** 0.4.0 — + word-by-word, mushaf-style reading, source-based assistant, planner/journals, sadaqah/qurbani, Kids & Family, wallpapers, nearby mosques (OSM)

## 1. Principles

- **Offline-first:** Quran, prayer calculation, dua, dhikr, hadith starter
  collection, calendar, tracker and quiz all work with zero network.
  No account, no registration, no API keys.
- **Verified content only:** religious texts come from recorded datasets
  (see `CONTENT_SOURCES.md`), never typed from memory. Every dua/hadith
  shows its reference; hadith shows grading where available.
- **No fake features:** every visible button works. Unbuilt modules are
  listed on an in-app Roadmap screen, not presented as working screens.
- **Bilingual-first:** default UI is Bangla + English together
  (Bangla primary, English secondary, e.g. "সালাত · Prayer").
  Switchable to Bangla-only or English-only in onboarding/Settings.
  Arabic is used for Quran/dua text with RTL rendering.

## 2. Folder structure (feature-based, clean layers)

```
noor/
  pubspec.yaml
  assets/data/            # bundled verified datasets (offline)
    quran.json            # 114 surahs, Arabic + BN + EN (4.4 MB)
    hadith.json           # verified starter collection (20)
    asma.json             # 99 Names AR + translit + BN + EN
    content.json          # duas, Salah lessons, dhikr, quiz, knowledge, events
  lib/
    main.dart
    app/
      app.dart            # MaterialApp.router, theme wiring
      router.dart         # GoRouter shell + routes
    core/
      theme.dart          # Material 3, emerald/white/gold, light+dark
      l10n.dart           # bilingual helper (both/bn/en), ArabicText RTL
      store.dart          # Riverpod AppState + SharedPreferences persistence
      prayer_calc.dart    # offline solar prayer times, methods, Qibla
      hijri.dart          # tabular Hijri conversion
      zakat.dart          # zakat calculation
    data/
      data_service.dart   # loads/parses bundled datasets (repositories)
    features/
      onboarding.dart  home.dart  quran.dart (list/reader/memorize)
      prayer.dart (times + Qibla dial + locations)
      salah_academy.dart  dua.dart  dhikr.dart  hadith.dart  asma.dart
      calendar.dart  zakat_screen.dart  tracker.dart  quiz.dart
      knowledge.dart  settings.dart  more.dart (hub + roadmap)
      ramadan.dart  hajj.dart  arabic.dart   (v0.2.0)
      search.dart  stories.dart  app_lock.dart   (v0.3.0)
    core/ additions (v0.2.0): notifications.dart (planner + plugin),
      ramadan.dart (countdown/fasting), audio_url.dart (CDN URLs)
    features/ additions (v0.4.0): assistant.dart, planner.dart,
      finance.dart, kids.dart, wallpapers.dart, mosque.dart, mushaf.dart
    core/ additions (v0.4.0): assistant.dart (retrieval, cited),
      planner.dart (tasks/journals/sadaqah/weekly report),
      mosque.dart (Overpass query/parse), wallpaper_save*.dart
    core/ additions (v0.3.0): search.dart (global offline search),
      pin.dart (app-lock hashing), audio_cache.dart (+ conditional
      io/web impls), location_service.dart (GPS + compass heading)
    widgets/
      common.dart         # DataGate, DuaCard, SectionTitle, helpers
  test/noor_test.dart     # unit tests (prayer, qibla, hijri, zakat, data)
  docs/                   # this documentation set
```

## 3. Dependency plan (minimal, free, open source)

| Package | Purpose | Why |
|---|---|---|
| flutter_riverpod | State management | Master prompt requirement; testable providers |
| go_router | Navigation | Declarative routes + shell bottom navigation |
| shared_preferences | Local persistence | Settings, bookmarks, tracker, progress (v1) |
| flutter_local_notifications + timezone | Prayer reminders (Android/iOS) | 7-day rolling schedule from offline calc; kIsWeb-guarded |
| just_audio | Quran ayah streaming/cache playback | Web-compatible; graceful offline failure |
| geolocator | GPS prayer/Qibla location | User-initiated, permission flow, preset/manual fallback |
| sensors_plus | Magnetometer Qibla compass | Heading stream; static dial fallback where no sensor |
| path_provider + http | Offline audio cache | Per-surah ayah MP3 download to app documents; web stub |
| crypto | PIN hashing | Salted iterated SHA-256; PIN never stored |

Deliberately **not** added yet (later phases, each must build cleanly and
be genuinely used): Drift/SQLite (schema designed below; v1 persistence
is a single JSON document in SharedPreferences — honest trade-off,
migration path is the schema), flutter_local_notifications (azan),
geolocator (GPS), compass sensor, audio player (needs licensed audio),
Supabase (optional sync). Adding them now without working features
would be dead weight and fake functionality.

## 4. Database design

### v1 (implemented): SharedPreferences JSON document `noor_state_v1`
One versioned JSON object holding settings + user data (see
`lib/core/store.dart` `AppState.toJson`). Export = that JSON;
reset = delete key. Suitable for single-user local data at this scale.

### Planned Drift/SQLite schema (Phase 6+ migration, designed now)

```sql
CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT);
CREATE TABLE bookmarks(surah INT, ayah INT, created_at INT,
                       PRIMARY KEY(surah, ayah));
CREATE TABLE reading_progress(surah INT PRIMARY KEY, last_ayah INT,
                              updated_at INT);
CREATE TABLE tracker_day(date TEXT PRIMARY KEY, fajr INT, dhuhr INT,
  asr INT, maghrib INT, isha INT, quran_pages INT, fasting INT);
CREATE TABLE amal_day(date TEXT, item_id TEXT, done INT,
                      PRIMARY KEY(date, item_id));
CREATE TABLE dhikr_log(date TEXT, dhikr_id TEXT, count INT,
                       PRIMARY KEY(date, dhikr_id));
CREATE TABLE favorites(kind TEXT, item_id TEXT,
                       PRIMARY KEY(kind, item_id)); -- asma/hadith/dua
CREATE TABLE lesson_progress(lesson_id TEXT PRIMARY KEY, done INT);
CREATE TABLE quiz_result(id INTEGER PRIMARY KEY, date TEXT,
                         score INT, total INT);
CREATE TABLE memorization(surah INT PRIMARY KEY, ayahs_done INT,
                          last_revised INT);
-- Content tables (when corpus grows beyond bundled JSON):
CREATE TABLE quran_ayah(surah INT, ayah INT, arabic TEXT, bn TEXT,
  en TEXT, juz INT, page INT, PRIMARY KEY(surah, ayah));
CREATE TABLE hadith(collection TEXT, number INT, arabic TEXT, bn TEXT,
  en TEXT, grade TEXT, section TEXT, PRIMARY KEY(collection, number));
```

## 5. Core algorithms (all offline, unit-tested)

- **Prayer times:** PrayTimes-style solar position (declination +
  equation of time), hour-angle for twilight angles per method
  (Karachi 18/18, MWL 18/17, ISNA 15/15, Egypt 19.5/17.5,
  Umm al-Qura 18.5° + 90 min, Diyanet, Kuwait, Qatar, Singapore,
  Tehran), Hanafi (×2) / Shafi'i (×1) Asr shadow factor,
  per-prayer minute adjustments, manual lat/lng/UTC offset + presets
  (Jamalpur default 24.9196, 89.9376, UTC+6).
- **Qibla:** great-circle initial bearing to Kaaba (21.4225, 39.8262);
  Jamalpur ≈ 276.4°. Compass-style dial UI; live sensor in a later phase.
- **Hijri:** tabular (civil/arithmetic) calendar, labelled in-app as
  calculated — moon sighting may differ by one day.
- **Zakat:** nisab 87.48 g gold / 612.36 g silver, 2.5%, debts deducted,
  user-entered prices (app claims no market prices), fatwa disclaimer.

## 6. Phase plan (master prompt phases → status)

| Phase | Scope | Status in v0.1.0 |
|---|---|---|
| 1 | Setup, architecture, theme, navigation, onboarding | ✅ Done |
| 2 | Home, Quran, prayer times, Qibla | ✅ Done (full Quran AR+BN+EN) |
| 3 | Salah Academy, memorization, dua, tasbih | ✅ Done (core content) |
| 4 | Hadith, Asma, education, quizzes | 🟡 Partial: starter hadith (20, verified), 99 Names, knowledge articles, quiz |
| 5 | Calendar, Ramadan, Zakat, Hajj/Umrah | 🟡 Partial: Hijri calendar + converter, zakat calculator |
| 6 | Tracker, Arabic learning, audio | 🟡 Partial: worship tracker |
| 7 | AI assistant, community, advanced | ⏳ Roadmap |
| 8 | Offline optimization, accessibility, security, testing | 🟡 Partial: offline-first already, unit tests; app lock later |
| 9 | Final QA, release prep, documentation | 🟡 This doc set; store release later |

Module-by-module status for all 30 master-prompt modules is in
`ROADMAP.md`.
