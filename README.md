# Mabu Workout (馬步)

A minimal, offline Android app for horse-stance training. Get into your 馬步,
hold it, tap Done — the app remembers every second you stood there.

One exercise, one number: how long you can hold. No accounts, no cloud, no
network permission. The database lives on the phone.

## Screenshots

| Train | Countdown | New record | History |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/train.png" width="200" alt="Train tab showing best hold 0:13, a one-day streak and 0:27 today, with a large START HOLD button"> | <img src="docs/screenshots/countdown.png" width="200" alt="Centred five-second countdown reading 4 inside a draining cinnabar ring above Cancel"> | <img src="docs/screenshots/record.png" width="200" alt="Hold at 0:14 in a celadon ring with a NEW RECORD stamp, Best 0:13 beneath, Give up and Done buttons"> | <img src="docs/screenshots/history.png" width="200" alt="History tab with the last seven days chart, Wednesday 0:49, a day header reading 2026-12-02, 0:49 total and four holds each with a delete icon"> |
| Best, streak, today, and the one action | The countdown sits on the window centre line | Passing your best turns the ring celadon | Chart totals, day totals, and visible delete |

## What it does

**Train** — your best hold, your current streak, and today's total. The big
START HOLD button opens the timer.

**The timer** — a 5-second countdown ("Get into your 馬步") with a ring that
drains away, then a drift-free count-up from the moment the hold really began.
The ring fills against your personal best; the instant you pass it the ring
turns celadon and a stamped NEW RECORD mark fades in, so a record is noticed
without being announced. A short haptic marks the start of the hold and the
first instant of a record. Done freezes the duration and asks `Hold 1:23. Save?`;
Discard or the back gesture asks before throwing a hold away. The screen stays
awake for the whole hold; if the OS refuses the wakelock the timer keeps
running anyway.

**History** — the last seven days as bars in seconds (a 40-second day is
visible, not a sliver of a minute), each day's total printed beneath its bar,
then every hold grouped by day as `2026-11-27, 4:30 total`. Each row carries a
visible delete icon, and long-press also deletes after a confirmation. A fresh
install shows the chart and a short empty message with a Start a hold button.

**Settings** — a daily reminder at a time you pick (18:00 by default). On
Android 13+ the app asks for notification permission; if you refuse, the switch
falls back to off, nothing is scheduled, and a snackbar says why. The reminder
survives reboots and app updates.

Every hold is saved locally in SQLite. A streak counts consecutive days ending
today — or ending yesterday, if you have not trained yet today, so the streak
is never broken by the day still in progress.

## Design — "The Lamplit Hall" (燈下武館)

| Token | Value | Used for |
|---|---|---|
| ink | `#171310` | screen background, native launch, icon ground |
| surface | `#221C16` | dialogs, snackbars, ring track |
| hairline | `#3A3127` | 1 px rules, borders, dividers |
| nav ink | `#12100C` | navigation bar and rail |
| paper / muted | `#F2EADA` / `#B9AC97` | copy and labels (15.4:1 / 8.3:1 on ink) |
| cinnabar | `#D65A3A` | seal, values, ring, the one filled action |
| celadon | `#8FBF9F` | streak, record ring and stamp, saved check |

Source Serif 4 carries the display, numerals and headings; Noto Sans carries
interface copy and labels; a two-glyph subset of Noto Serif SC
(`assets/fonts/MabuCJK-Subset.ttf`, 3.7 kB) draws 馬步, see
`assets/fonts/FONTS.md`. The page is ruled with hairlines rather than carded,
one filled cinnabar surface is allowed per screen, celadon is reserved for what
is earned, and a tiled paper grain sits over the whole app. There are no
shadows, gradients or glows, and nothing animates forever.
`DESIGN.md` is the full system.

## Stack

Flutter stable (Material 3 via `material_ui`), sqflite, shared_preferences,
flutter_local_notifications + timezone, wakelock_plus. No state-management
package: dependencies are injected through constructors and screens listen with
`ListenableBuilder`.

## Run

```bash
flutter pub get
flutter run                      # debug, on a connected device or emulator
```

## Test

```bash
flutter analyze                  # must print "No issues found!"
flutter test                     # unit + widget suites
```

Notes for anyone extending the tests:

- Widget tests use `sqflite_common_ffi` with the **no-isolate** factory — the
  isolate factory never completes under fake-async pumps.
- Time is injected: `SessionRepository`, `TrainScreen`, `HistoryScreen` and
  `TimerScreen` all take a `DateTime Function() clock`, so "today", a streak or
  a hold of 40 minutes never depends on the wall clock or on waiting.
- Increment the fake clock **before** `pump(duration)`; ticks scheduled inside a
  long pump fire at its end.
- Kill stray `flutter_tester` processes if a build ever fails with "failed to
  delete build/native_assets/...".

## Build

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```

`flutter install`, or `adb install build/app/outputs/flutter-apk/app-release.apk`
on a device.

The release APK carries `applicationId com.mabu.workout`, the label
"Mabu Workout", and the permissions POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED
and VIBRATE — nothing else.

## Layout

```
android/app/src/main/res/    launch themes (ink, light + dark, v31 splash), icons
assets/fonts/                Source Serif 4, Noto Sans, MabuCJK subset + OFL licences
assets/icon/                 source icon (cinnabar seal with 馬 on the ink tile)
assets/images/               tiled paper grain overlay
lib/
  data/       app_database (schema, path), session_repository (CRUD + aggregates), stats (pure)
  models/     session
  services/   reminder_service, settings_controller, wakelock_service
  ui/         splash, shell, train, timer, history, settings, theme
test/         unit + widget suites, test/support/fakes.dart
docs/screenshots/  release-build screens used in this README
docs/superpowers/  design spec, implementation plan, conformance log
```
