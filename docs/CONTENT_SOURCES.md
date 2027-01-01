# NOOR — Content Sources & Verification

Rule: **no Quranic text or hadith is ever typed from memory or
fabricated.** Every dataset below was fetched from a named source,
validated programmatically, and is bundled offline in `assets/data/`.
Fetched 2027-01-01.

## 1. Quran — `assets/data/quran.json` (4.4 MB)

| Layer | Source | Edition |
|---|---|---|
| Arabic (Uthmani script) | AlQuran Cloud API `api.alquran.cloud/v1/quran/quran-uthmani` (text originates from Tanzil) | quran-uthmani |
| English translation | AlQuran Cloud API | `en.sahih` — Saheeh International |
| Bengali translation | AlQuran Cloud API | `bn.bengali` — Muhiuddin Khan |

- Full 114 surahs, Arabic + BN + EN aligned ayah-by-ayah.
- **Validation performed:** 114 surahs in each edition; ayah counts
  identical across the three editions for every surah; total
  **6,236 ayahs**; spot counts Al-Fatihah 7, Al-Baqarah 286, Ya-Sin 83,
  An-Nas 6. Enforced again by unit tests (`test/noor_test.dart`).
- Attribution is shown in the Quran reader and Settings → About.
  Tanzil text is distributed for free use with attribution; Saheeh
  International and Muhiuddin Khan translations are widely distributed
  for non-commercial educational use via AlQuran Cloud. **Before any
  commercial/store release, re-confirm translation licensing** or swap
  to a clearly licensed edition.
- Quranic duas in the Dua library store only a `quranRef` (surah:ayah)
  and resolve their Arabic/translation from this dataset at runtime —
  the text is never re-typed.

## 2. Hadith — `assets/data/hadith.json` (20 hadith)

- Source: **fawazahmed0/hadith-api** open dataset (via jsDelivr CDN),
  editions `ara-*`, `eng-*`, `ben-*` per collection.
- Selected only well-known hadith whose collection + number could be
  verified against the returned text: Sahih al-Bukhari 1, 8, 13, 52, 69,
  5027, 6018, 6114, 6407, 6412, 6464, 6502, 7280; Jami at-Tirmidhi
  2317, 2518, 3372; Sunan Abi Dawud 4607, 4941; Sunan an-Nasa'i 4995;
  Sunan Ibn Majah 4227.
- Grading shown in-app: Bukhari entries labelled Sahih (in Sahih
  al-Bukhari); others show the dataset's grader attributions
  (e.g. Al-Albani: Sahih). A candidate with weak grading
  (Ibn Majah 224, graded Very Daif) was **excluded**.
- Sahih Muslim was **excluded from v1** because that dataset's Muslim
  numbering is sequential-with-repetitions and does not match standard
  reference numbers — including it risked wrong citations.
- Bengali text for Bukhari 69 was missing in the source; the app falls
  back to English for that entry (visible behaviour, not hidden).
- The full six-book corpus is a later phase requiring a licensed,
  verified dataset with standard numbering (see ROADMAP.md).

## 3. Asma ul Husna — `assets/data/asma.json` (99 names)

- Arabic, transliteration, English meaning: **AlAdhan API**
  `api.aladhan.com/v1/asmaAlHusna`.
- Bengali pronunciation + meaning: standard Bengali translations added
  editorially (translation of names, not scripture). Count validated = 99.

## 4. Curated educational content — `assets/data/content.json`

Duas (20), Salah Academy lessons (13), dhikr list (10), quiz (15),
knowledge articles (6), calendar events (9). Editorial rules applied:

- Every dua/lesson carries a source reference (Quran surah:ayah or
  hadith collection + number) displayed in the app.
- Arabic wordings are the well-known transmitted texts for those
  references (e.g. Sayyidul Istighfar — Bukhari 6306; dua between
  prostrations — Abu Dawud 874; tashahhud — Bukhari 831).
- Fard / wajib / sunnah are distinguished; known madhab differences
  (e.g. reciting Al-Fatihah behind the imam, ruling of tashahhud/durood)
  are noted neutrally with "follow your school/scholar".
- **No invented dhikr counts or rewards.** The only prescribed count
  shown is the post-prayer 33×33×33 (Sahih Muslim 595), cited.
  Other tasbih targets are labelled personal.
- Calendar events that depend on moon sighting are labelled as such.
- This content should receive qualified scholarly review before public
  release (master prompt requirement) — flagged in ROADMAP.md.

## 5. Calculation references

- Prayer methods: published authority angles (Karachi, MWL, ISNA,
  Egypt, Umm al-Qura, Diyanet, Kuwait, Qatar, Singapore, Tehran) as
  documented by PrayTimes/AlAdhan conventions.
- Hijri: tabular civil calendar (arithmetic), labelled calculated.
- Zakat nisab: 87.48 g gold / 612.36 g silver (commonly used values),
  2.5% rate; calculator disclaimer shown in-app.

## 6. v0.2.0 additions (fetched/verified 2027-01-01)

### Hadith expansion: 20 → 48
Same fawazahmed0/hadith-api open dataset (jsDelivr), editions
`ara-*`/`eng-*`/`ben-*`. 28 added, each fetched individually and its
English text checked against the known hadith before inclusion:
Bukhari 9, 10, 11, 15, 16, 39, 100, 527, 1894, 1904, 2442, 3461,
6011, 6136, 6416, 6465, 6474, 7376, 7563; Tirmidhi 2002, 2485, 2516,
2910; Abu Dawud 4811, 4943; Nasa'i 5500; Ibn Majah 220, 271.
Candidates with weak/disputed grading were excluded (e.g. Tirmidhi
2733, 3733; Abu Dawud 4903; Ibn Majah 228, 249, 4100, 4250; Ibn Majah
4102 graded Very Daif by one grader). A unit test enforces: no entry
whose shown grade contains "Daif", no duplicates. Sahih Muslim still
excluded for the numbering reason in §2.

### Dua expansion: 20 → 44
- 10 hadith-based duas whose Arabic matn was taken from the fetched
  dataset text above: iftar (Abu Dawud 2357, Hasan — the better-known
  "Allahumma laka sumtu" wording, Abu Dawud 2358, is graded Daif in
  the dataset and was **not** used), Laylatul Qadr (Tirmidhi 3513),
  after adhan (Bukhari 614), entering/leaving toilet (Bukhari 142;
  Tirmidhi 7), rain (Bukhari 1032), visiting the sick (Bukhari 5675),
  sneezing (Bukhari 6224), worry/debt (Bukhari 6369), distress
  (Abu Dawud 1525).
- 14 Quranic duas added as `quranRef` only (3:8, 3:147, 7:23, 14:41,
  17:24, 18:10, 20:25, 21:87, 23:118, 25:74, 28:24, 2:250, 59:10,
  66:8) — Arabic/translation resolve from the verified bundled Quran
  dataset at runtime, never re-typed. Bangla pronunciations are
  editorial aids, not scripture.
- Knowledge +4 articles (prophets, sahabah, history timeline,
  aqeedah), Ramadan articles (4) and Hajj steps (13) + checklist
  (16) are educational summaries with Quran/hadith references shown
  in-app; madhab differences noted neutrally. Arabic letters/vocab
  are standard language-learning content (not religious text).

### Quran audio (online streaming only)
- Reciter: Mishary Rashid Alafasy, 128 kbps, one MP3 per ayah from
  the Islamic Network CDN:
  `https://cdn.islamic.network/quran/audio/128/ar.alafasy/{globalAyah}.mp3`
  (global ayah number 1–6236; e.g. 1:1 → 1, 112:1 → 6222).
- **Verified 2027-01-01** with `curl -I`: ayahs 1, 6222, 6231, 6236
  returned HTTP 200 `audio/mpeg`. everyayah.com pattern
  (`Alafasy_128kbps/001001.mp3`, `112001.mp3`) also returned 200 but
  publishes no licence terms, so the Islamic Network CDN — whose
  published terms describe recitations as licensed for free
  non-commercial redistribution at published bitrates, copyrights
  remaining with reciters — was chosen. Audio is streamed, never
  bundled/downloaded/redistributed by the app, and labelled
  online-only in the reader. Re-confirm licensing before any
  commercial/store release; remove on rights-holder request.

## 7. v0.3.0 additions (fetched/verified 2027-01-01)

### Tafsir starter — `assets/data/tafsir.json` (11 KB)
- **Tafsir al-Muyassar** (King Fahad Quran Complex), Arabic, via
  AlQuran Cloud edition `ar.muyassar`
  (`api.alquran.cloud/v1/surah/{s}/ar.muyassar`), for Al-Fatihah +
  last 10 surahs (105–114), 55 ayahs, counts validated against the
  bundled Quran dataset and enforced by unit test.
- AlQuran Cloud's tafsir editions are Arabic-only (muyassar, jalalayn,
  qurtubi, miqbas, waseet, baghawi — checked via
  `/v1/edition?format=text&type=tafsir`); no verified free BN/EN
  tafsir edition was found, so BN/EN tafsir is honestly deferred
  rather than machine-translated or invented. The reader labels the
  tafsir as Arabic al-Muyassar with its source. Re-confirm licensing
  before any commercial/store release.

### Story Mode — 12 stories in `content.json`
8 prophets (Adam, Nuh, Ibrahim & Ismail/Kaaba, Yusuf, Musa &
Pharaoh, Yunus, Isa & Maryam, Muhammad ﷺ Hijrah), 3 sahabah
(Abu Bakr, Umar, Bilal), 1 children (woman and the thirsty dog,
Sahih al-Bukhari 3321). Quranic stories cite surah:ayah ranges;
details the Quran does not specify (names, dimensions, places) were
deliberately omitted and the in-app authenticity note says so.
Popular weak-chain anecdotes (e.g. in Umar's story) were excluded.
The sacrifice son is not named/asserted. Scholarly review still
required before public release.

### Quiz expansion: 15 → 48
8 per category (Quran/Hadith/Salah/Dua/Prophets/History), each
category spanning easy/medium/hard, every question referenced.
Disputed items excluded (e.g. "heart of the Quran" Ya-Sin,
Tirmidhi 2887; first-thing-accounted, Tirmidhi 413). Note:
Tirmidhi 3513 (Laylatul Qadr dua) was graded hasan sahih by
Tirmidhi; some later grading discussion exists — flagged here for
the scholarly-review pass.

### Offline audio downloads
Same Alafasy/Islamic Network CDN source as §6 streaming; v0.3.0
additionally caches downloaded ayah MP3s in app documents storage
for offline playback on the user's own device (not redistributed).
Re-confirm licensing before commercial/store release.

## 8. v0.4.0 additions (fetched/verified 2027-01-01)

### Word-by-word — `assets/data/wordbyword.json` (225 KB)
- Source: **Quran.com API v4 (Quran Foundation)**,
  `api.quran.com/api/v4/verses/by_chapter/{ch}?words=true&word_fields=text_uthmani&language={en|bn}&per_page=300`
  for surahs 1 and 78–114. Per word: Arabic `text_uthmani`,
  transliteration, English meaning, Bengali meaning (`language=bn`
  returns genuine Bengali; `word_translation_language=bn` alone
  silently falls back to English — tested and avoided).
- Coverage: 38 surahs, **571 ayahs, 2,337 words**, every word with
  ar/tr/en/bn (0 missing). Ayah counts validated against the bundled
  Quran dataset; enforced by unit tests. End-of-ayah markers excluded.
  Note: Quran.com word lists exclude the Bismillah prefix on first
  ayahs (except Al-Fatihah), unlike the bundled ayah text.
- Attribution: **Quran data provided by Quran Foundation** (shown in
  the reader; per Quran Foundation API docs, attribution must be in a
  clearly identifiable place). Review Quran Foundation Developer
  Terms re offline bundling/sync before any public/store release.

### Source-based assistant (no new content)
Retrieval only over the bundled datasets above; every answer cites
its reference, no-match returns an honest "not found", and the UI
states it is not a mufti. No LLM, no generated religious text.

### Nearby mosques / halal food (online, not bundled)
OpenStreetMap data via the public Overpass API
(`overpass-api.de`), queried around the saved location:
`amenity=place_of_worship + religion=muslim`, and restaurants/cafes
tagged `diet:halal=yes|only`. Data © OpenStreetMap contributors
(ODbL), attribution shown in-app. Coverage/completeness depends on
OSM mapping; halal tags are contributor-supplied and the UI tells
users to verify. Nothing is stored from the response.

### Wallpapers / planner / finance / kids (no new religious text)
Wallpaper ayah/dua text resolves from the verified bundled Quran/Dua
datasets with references shown; patterns/gradients are generated in
code (no copyrighted images). Inheritance content is educational
summary citing Surah An-Nisa 4:11–12, 4:176 with a no-fatwa
disclaimer. Planner/journals/sadaqah are user-entered local records.
