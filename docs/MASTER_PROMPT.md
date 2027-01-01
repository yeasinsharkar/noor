# NOOR (نور) — Master Prompt (condensed) & Phase Status

Source: Arafat's master prompt, 2027-01-01. This is a faithful
condensation; the full text lives in the conversation/goal record.

**Project:** NOOR (نور) — Your Complete Islamic Companion.
**Stack:** Flutter/Dart, Material 3, Riverpod, GoRouter, SQLite/Drift
(planned schema; v1 SharedPreferences), optional Supabase,
local notifications, audio, geolocation, compass, secure storage.
**Audience:** beginners, students, regular worshippers, families,
Muslims worldwide. **Design:** emerald green + white + subtle gold,
premium Islamic UI, BN/AR/EN (+HI/UR later), RTL Arabic.
**Language decision (2027-01-01):** default **Bangla + English both**
(Bangla primary, English secondary), switchable in settings.
**Offline-first:** Quran, translations, Salah lessons, dua, dhikr,
tracker, bookmarks, local search must work offline.
**Accuracy (highest priority):** never invent Quran/Hadith, verified
datasets, references + grading, distinguish fard/sunnah/optional,
explain madhab differences, no invented rewards/counts, scholarly
review before publication.
**Quality:** fast, lightweight, low/mid-range Android, error/empty
states. **Workflow:** 9 phases, one working module at a time, analyze +
test after each phase, no placeholder buttons as complete, document
external dependencies honestly.

**30 modules:** Home, Quran, Prayer, Salah Academy, Memorization,
Dua/Azkar, Dhikr/Tasbih, Hadith, Asma ul Husna, Knowledge, Learning
Academy, Quiz, Calendar, Ramadan, Zakat/Finance, Hajj/Umrah,
Qibla/Travel, Tracker, AI Assistant, Lifestyle, Audio/Media,
Family/Community, Knowledge Graph, Story Mode, Arabic Learning,
Personalization, Notifications, Offline/Data, Security/Accessibility,
Admin/CMS. (Status per module: `ROADMAP.md`.)

**Phases:** 1 setup/architecture/onboarding · 2 home/Quran/prayer/Qibla ·
3 Salah Academy/memorization/dua/tasbih · 4 hadith/asma/education/quiz ·
5 calendar/Ramadan/zakat/hajj · 6 tracker/Arabic/audio ·
7 AI/community/advanced · 8 offline/accessibility/security/testing ·
9 QA/release/docs.

## Phase status (v0.1.0, 2027-01-01)

- Phase 1 ✅ · Phase 2 ✅ · Phase 3 ✅ (core content)
- Phase 4 🟡 starter hadith/asma/knowledge/quiz
- Phase 5 🟡 calendar + zakat · Phase 6 🟡 tracker
- Phases 7–9 ⏳ (docs/testing partially done)
- Verified: `flutter analyze` no errors/warnings (info-level
  material.dart deprecations from Flutter 3.50 only);
  `flutter test` 15/15 pass. APK build blocked only by sandbox
  direct-TCP denial breaking Gradle daemon IPC — see TESTING.md.
- Nothing published; no GitHub push; free routes only.
