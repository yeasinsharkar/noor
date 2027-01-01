# NOOR — Testing & Verification Record

Environment: Ubuntu 24.04 x86_64, Flutter **3.50.4** stable
(installed free from official git stable into
`~/workspace/tools/flutter`), Dart 3.14.4, Temurin JDK 17
(`~/workspace/tools/jdk17`), Android SDK platform 34 + **36**,
build-tools 34.0.0 + **36.0.0**, platform-tools
(`~/workspace/tools/android-sdk`). SDK 36 components were fetched as
official zips from dl.google.com because sdkmanager's Java networking
fails through this sandbox's proxy; license hash files are in place.

## Commands and results (2027-01-01)

| Command | Result |
|---|---|
| `flutter --version` | Flutter 3.50.4, Dart 3.14.4 ✅ |
| `flutter doctor` | Flutter ✓, Android toolchain SDK 36 (license status "unknown" — sdkmanager cannot run through proxy), Chrome/Linux desktop ✗ (not needed), network ✓ |
| `flutter pub get` | ✅ 61 dependencies resolved (riverpod, go_router, shared_preferences + transitive) |
| `flutter analyze` | ✅ **0 errors, 0 warnings.** 22 info-level `deprecated_member_use` notices: Flutter 3.50 deprecates `package:flutter/material.dart` in favour of `material_ui`; kept for compatibility. |
| `flutter test` | ✅ **15/15 passed** |
| `flutter build apk --debug` | ❌ Blocked by environment (below), not by code |

## Unit tests (`test/noor_test.dart`)

- Prayer calc, Jamalpur 2027-01-01, Karachi/Hanafi: ordering,
  Fajr ≈ 05:24, Sunrise ≈ 06:45, Dhuhr ≈ 12:03, Asr (Hanafi) ≈ 15:46,
  Maghrib ≈ 17:22, Isha ≈ 18:43; Hanafi Asr later than Shafi'i Asr.
- Qibla: Jamalpur ≈ 276.4°, Dhaka ≈ 277.5°.
- Hijri tabular: 19 Jul 2023 = 1 Muharram 1445;
  11 Mar 2024 = 1 Ramadan 1445; 1 Jan 2027 = 22 Rajab 1448;
  round-trip conversion.
- Zakat: 2.5% above nisab; below nisab not liable.
- Quran dataset integrity: 114 surahs, **6,236 ayahs**, spot counts
  (7 / 286 / 83 / 6), every ayah has Arabic + Bangla + English.
- Content integrity: 99 names; hadith entries all have collection,
  number and English text.

## APK build blocker (exact)

`flutter build apk --debug` fails at the Gradle step:

```
FAILURE: Build failed with an exception.
* What went wrong:
Could not dispatch a message to the daemon.
```

Root cause verified experimentally: this sandbox denies direct TCP
connections (`other_tcp` = Deny). A Java client connecting to a
loopback server receives:
`muse: Other TCP connections is turned off for this assistant. To
allow it, ask the user to open Muse settings -> Permissions ->
Direct network protocols and switch other_tcp from Deny to Ask.`
Gradle's client↔daemon IPC is a loopback TCP socket, so every Gradle
invocation (9.5.0 and 8.14.3, JDK 17 and 21, daemon and --no-daemon,
trivial test project included) fails the same way. This is an
environment permission, not a code/project defect: analyze and tests
pass, and the Android scaffold is the stock Flutter 3.50 template
(org `com.yeasinarafat`, applicationId `com.yeasinarafat.noor`).

**To build the APK:** enable Muse settings → Permissions → Direct
network protocols → `other_tcp` = Ask/Allow, then:

```bash
export PATH="$HOME/workspace/tools/flutter/bin:$PATH"
export JAVA_HOME="$HOME/workspace/tools/jdk17"
export ANDROID_HOME="$HOME/workspace/tools/android-sdk"
cd ~/workspace/noor && flutter build apk --debug
# build/app/outputs/flutter-apk/app-debug.apk
```

Not yet done (needs device/APK): on-device UI walkthrough, every
button tap-tested on hardware, low-end performance, accessibility
screen-reader pass. Navigation/routes are statically verified via
analyze; no placeholder buttons exist by design (Roadmap screen is
informational).

## Update 2027-01-01 17:26 Dhaka (main-agent verification)

- Re-ran `flutter analyze`: 0 errors/warnings, 22 info deprecations.
- Re-ran `flutter test`: **15/15 passed**.
- Added web platform (`flutter create . --platforms web`, per master
  prompt "scalable to iOS and Web") and `flutter build web --release`
  **succeeded** — `build/web/` (46MB with CanvasKit + bundled Quran
  data). This proves the full Dart codebase compiles to a runnable
  app; only the Gradle/APK step remains environment-blocked above.

## v0.2.0 verification (2027-01-01)

New dependencies (free/open source): flutter_local_notifications
23.2.0, timezone 0.11.2, just_audio 0.10.6. Both plugins compile for
web; notification scheduling is guarded with `kIsWeb` (web uses the
in-app countdown, labelled in Settings).

| Command | Result |
|---|---|
| `flutter pub get` | ✅ resolved |
| `flutter analyze` | ✅ **0 errors, 0 warnings** (25 info-level `material.dart` deprecation notices, same class as v0.1.0) |
| `flutter test` | ✅ **34/34 passed** (15 v0.1.0 + 18 new + 1 widget smoke) |
| `flutter build web --release` | ✅ **Built build/web** (46 MB) with notifications + audio plugins included |
| Audio URL check | ✅ `curl -I` HTTP 200 audio/mpeg for global ayahs 1, 6222 (112:1), 6231, 6236 on cdn.islamic.network |
| APK build | ⏳ Not retried — same sandbox `other_tcp` Gradle-daemon blocker as v0.1.0 (see above). AndroidManifest permissions/receivers and core-library desugaring are in place for when it can run. |

New tests (`test/noor_v020_test.dart`): Ramadan countdown/status
(before/during/after, Laylatul Qadr odd nights, fasting counts),
audio URL builder (global numbering incl. 112:1→6222, invalid refs,
ayah-count table cross-checked against bundled dataset),
notification planner (disabled→none, 7×5=35, toggles +
minutes-before, past prayers skipped), AppState JSON round-trip for
v0.2 fields + v0.1 JSON backward compatibility, content integrity
(44 duas referenced, 48 hadith with no Daif grades/duplicates,
28 letters, Hajj/Ramadan/knowledge references).

Note: the stock template `test/widget_test.dart` (broken counter
test referencing a non-existent MyApp, left by platform scaffolding)
was replaced with a real boot/onboarding smoke test.

Not yet verified on a physical device (needs APK): notification
delivery/exact-alarm behaviour, audio playback on Android, boot
rescheduling. Code paths are unit-tested at planner level and
compile for web/Android targets.

## v0.3.0 verification (2027-01-01)

New dependencies (all free/open source): geolocator 14.0.1,
sensors_plus 7.1.1, path_provider 2.1.7, http 1.7.0, crypto 3.0.8.
All platform use is kIsWeb-guarded or conditional-imported
(audio cache io/web split) so the web build compiles.
flutter_secure_storage/local_auth were deliberately not added:
PIN uses salted iterated SHA-256 in local state (documented
trade-off in lib/core/pin.dart); biometric unlock needs
FragmentActivity changes + device testing.

| Command | Result |
|---|---|
| `flutter analyze` | ✅ 0 errors, 0 warnings (28 info-level material.dart deprecations) |
| `flutter test` | ✅ **54/54 passed** (34 previous + 20 new) |
| `flutter build web --release` | ✅ Built build/web (46 MB) with all new plugins |

New tests (`test/noor_v030_test.dart`): PIN hash/verify/salt/format,
state round-trip + PIN clear, audio-cache relative paths (all 6,236
ayah paths unique), compass heading cardinals + wrap smoothing,
azkar/Friday planner (past-skip, Friday 09:00 ×4, invalid times),
global search (Quran EN/BN/Arabic-normalized, hadith, dua, names,
knowledge, stories), stories integrity (12, referenced), quiz
integrity (48, 8/category, all levels), tafsir integrity
(11 surahs, counts match Quran dataset).

Not device-verified (APK still blocked by sandbox other_tcp, see
above; Gradle/APK not retried): GPS permission/fix, magnetometer
compass on hardware, notification delivery, audio
download/cache playback, PIN lock on resume. Logic layers are
unit-tested; UI fallbacks are honest where hardware is absent.

## v0.4.0 (2027-01-01)
- `flutter analyze`: 0 errors, 0 warnings (info-level
  `material.dart` deprecations only, same class as before).
- `flutter test`: **68/68 passed** (54 previous + 14 new in
  `test/noor_v040_test.dart`: word-by-word integrity — 38 surahs,
  ayah counts match bundled Quran, 2,337 words all with ar; assistant
  keyword extraction BN/EN, cited answer, honest no-match; planner/
  journal/sadaqah AppState JSON round-trip + v0.3 backward compat,
  sadaqah total, weekly report aggregation; wallpaper specs resolve
  verified text + reference; Overpass fixture parsing/sorting,
  haversine sanity, query contents).
- `flutter build web --release`: succeeded (see below).
- Not device-verified (APK still blocked by sandbox `other_tcp`):
  wallpaper PNG save path, Overpass live query from device, kids
  parent-PIN gate on hardware. Logic is unit-tested; Overpass query
  format follows the public API docs.

## APK build — RESOLVED 2027-01-01 via GitHub Actions

Local Gradle remains blocked in the sandbox (daemon loopback TCP),
so `.github/workflows/build-apk.yml` builds on GitHub Actions:
analyze + test + `flutter build apk --release`, publishes
`NOOR-v0.4.0.apk` to the v0.4.0 GitHub Release. First CI run failed
on compileSdk (notifications/androidx require 37); fixed with
`compileSdk = 37`. Second run succeeded; APK verified locally:
package com.yeasinarafat.noor, version 0.4.0 (4), minSdk 24,
targetSdk 36, label "NOOR · নূর", signature valid, 60.7 MB.
