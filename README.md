# NOOR (নূর) — Your Complete Islamic Companion

## 📱 Download the Android App

**[⬇️ Download NOOR v0.4.0 APK](https://github.com/yeasinsharkar/noor/releases/download/v0.4.0/NOOR-v0.4.0.apk)**

Or go to the [Releases page](https://github.com/yeasinsharkar/noor/releases) and tap `NOOR-v0.4.0.apk`.
Install on Android 7.0+ (allow "install from unknown sources" if asked).

Offline-first Islamic companion app in Flutter. **Default language:
Bangla + English together** (Bangla primary, English secondary),
switchable to Bangla-only or English-only. Arabic for Quran/dua text.

## What's working in v0.4.0 (v0.3.0 + word-by-word, mushaf-style reading, source-based assistant, planner/journals, sadaqah/qurbani, Kids & Family, wallpapers, nearby mosques)

- Onboarding with language choice (Both / বাংলা / English), emerald +
  white + gold Material 3 design, light/dark/system theme
- Home: Hijri (tabular) + Gregorian date, next prayer with live
  countdown, today's ayah & hadith, worship progress, quick access
- **Full Quran offline**: 114 surahs, Arabic (Uthmani) + Bengali
  (Muhiuddin Khan) + English (Saheeh International), surah/Juz search,
  reader with translation toggles, bookmarks, last-read, font size,
  night mode, memorization academy (short surahs)
- Prayer times: offline solar calculation, 10 methods (Karachi default),
  Hanafi/Shafi'i Asr, location presets (Jamalpur default) + manual
  lat/lng/UTC offset, per-prayer minute adjustments, Qibla bearing +
  live compass dial, GPS location
- Salah Academy: 13 step-by-step lessons (conditions, wudu, takbir,
  sana, Fatihah, ruku, sujud, tashahhud, durood, salam…) with Arabic,
  Bangla pronunciation/meaning, English meaning, references,
  fard/wajib/sunnah labels, progress tracking
- Dua & Azkar: 44 authentic duas by category, each with reference;
  Quranic duas resolved from the verified Quran dataset
- Quran audio: ayah-by-ayah streaming (Mishary Alafasy, Islamic
  Network CDN) with play/pause/prev/next/repeat + auto-advance;
  per-surah download for offline playback (device storage)
- Prayer notifications (Android/iOS): next 7 days from the offline
  calculation, per-prayer toggles, minutes-before; web shows the
  in-app countdown instead (labelled in Settings)
- Dhikr/Tasbih: counter, targets, custom dhikr, reset, today's total,
  haptics, references (no invented counts/rewards)
- Hadith: verified collection (48) with Arabic/BN/EN, grading,
  search, favorites — full six-book corpus is a later phase
- Asma ul Husna: 99 names, search, favorites
- Islamic calendar: Hijri month view, important dates, converter
- Zakat calculator (cash/gold/silver/business/debts, nisab, disclaimer)
- Worship tracker: prayers, Quran pages, fasting, amal checklist,
  7-day view — gentle, non-competitive
- Ramadan & Fasting: countdown, suhoor/iftar from prayer calc,
  fasting tracker, Laylatul Qadr nights, iftar/Qadr duas, articles
- Hajj & Umrah: 13-step guide (ihram → farewell tawaf) with
  references + persisted preparation/travel checklist (16 items)
- Arabic Learning starter: 28-letter alphabet (sound + example),
  30-word vocab flashcards (flip, known/unknown, persisted), quiz
- **Global search**: offline search across Quran ayahs (AR/BN/EN,
  Arabic diacritic-insensitive), hadith, duas, 99 Names, knowledge
  and stories, grouped results with navigation
- **Story Mode**: 12 verified stories (8 prophets, 3 sahabah,
  1 children) with references + authenticity notes, reading progress
- **GPS location** (permission flow, honest preset/manual fallback)
  and **live Qibla compass** (magnetometer dial rotation, calibration
  hint, magnetic-north note; static dial where no sensor)
- **App lock**: 4–8 digit PIN, salted iterated SHA-256 hash (PIN never
  stored/exported), re-locks after 30s in background, wrong-PIN
  cooldown. Biometrics not yet available
- **Azkar reminders**: morning/evening azkar at user-chosen times +
  Friday (Jumu'ah) reminder, Android/iOS; web labelled unavailable
- **Word-by-word Quran** (v0.4.0): Al-Fatihah + Juz 30 (38 surahs,
  571 ayahs, 2,337 words) Arabic + transliteration + BN + EN meanings,
  reader toggle. Quran data provided by Quran Foundation
- **Mushaf-style reading**: continuous Arabic flow per surah/Juz with
  ayah markers, night mode (labelled: not exact Madani pagination)
- **Source-based assistant**: offline retrieval over bundled verified
  Quran/Hadith/Dua/Knowledge/Stories, every answer cited, honest
  "not found" instead of inventing; not a mufti
- **Smart planner & journals**: prayer-block day planner, Good Deeds +
  Gratitude journals, gentle weekly report (all persisted/exportable)
- **Sadaqah tracker, Qurbani planner, inheritance (miras) education**
  (education only, no fatwa calculator)
- **Kids & Family mode**: big cards (stories/alphabet/short surahs/
  quiz/tasbih), parent PIN gate for Settings when a PIN is set
- **Islamic wallpapers**: generated in-app (pattern + verified
  ayah/dua with reference), PNG save on Android/iOS, web preview-only
- **Nearby mosques & halal food** (online): OpenStreetMap/Overpass
  around saved location, distance-sorted, OSM attribution shown
- **Offline audio cache**: download a surah's ayah audio to device
  storage, play from cache offline, downloaded indicator, cache
  size/clear in Settings (not on web — streaming only there)
- **Tafsir starter**: Tafsir al-Muyassar (Arabic, King Fahad Complex
  via AlQuran Cloud) for Al-Fatihah + last 10 surahs, per-ayah in the
  reader; BN/EN tafsir later (no verified free edition found)
- Quiz (**48 verified Q&A, 6 categories × easy/medium/hard**, with
  references, score history),
  Islamic knowledge articles (10: pillars, iman, aqeedah, prophets,
  sahabah, history timeline, seerah…)
- Settings: language, theme, method/madhab, adjustments, font size,
  data export (JSON) / reset, about + content sources, roadmap

Not yet built (honest list, also in-app Roadmap): tajweed colors,
word-by-word, full/BN-EN tafsir, mushaf page view, full hadith
corpus, advanced Arabic/tajweed courses, AI assistant, community,
cloud sync, biometric unlock, mosque/halal finder. See
`docs/ROADMAP.md`. Device-only paths (GPS, compass sensor,
notification delivery, audio download/playback, PIN lock on resume)
are code-complete and unit-tested at the logic level but still need
on-device verification once an APK can be built.

## Setup

Requirements: Flutter stable (built/tested with Flutter 3.50.4 /
Dart 3.14.4), JDK 17, Android SDK 36 + build-tools 36.

```bash
export PATH="$HOME/workspace/tools/flutter/bin:$PATH"   # this machine
export JAVA_HOME="$HOME/workspace/tools/jdk17"
export ANDROID_HOME="$HOME/workspace/tools/android-sdk"
cd ~/workspace/noor
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
# APK: build/app/outputs/flutter-apk/app-debug.apk
flutter run            # on a connected device/emulator
```

> **Known environment blocker on this machine:** the sandbox denies
> direct TCP (`other_tcp`), which blocks Gradle's daemon loopback IPC,
> so `flutter build apk` cannot complete here until the user enables
> Muse settings → Permissions → Direct network protocols →
> `other_tcp` = Ask/Allow. Analyze + tests pass; see
> `docs/TESTING.md` for the exact evidence.

## Docs

- `docs/ARCHITECTURE.md` — structure, dependencies, DB schema, phases
- `docs/CONTENT_SOURCES.md` — every dataset, license, verification
- `docs/ROADMAP.md` — all 30 modules: done / partial / next
- `docs/TESTING.md` — commands and results
- `docs/MASTER_PROMPT.md` — condensed master prompt + phase status

Content accuracy rule: no fabricated Quran/Hadith, ever. Sources and
references are shown in the app. Scholarly review is required before
public release.
