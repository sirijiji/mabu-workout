# Mabu Workout (馬步)

A minimal, offline Android app for horse-stance (馬步 *mabu*) training.
Hold the stance, tap Done, and track how long you can hold it.

## Features

- Free-hold timer with a 5-second get-ready countdown and a progress ring vs your personal best
- Personal best, current streak, and today's total on the home tab
- History: last-7-days minutes bars + holds grouped by day (long-press to delete)
- Daily reminder at a user-set time (Android 13+ notification permission aware)
- Branded splash screen, dark-red martial theme

## Stack

Flutter (Material 3, `material_ui`), sqflite, shared_preferences,
flutter_local_notifications + timezone, wakelock_plus.

## Run

```bash
flutter pub get
flutter run                      # debug, on a connected device/emulator
```

## Test

```bash
flutter analyze                  # must stay clean
flutter test                     # widget + unit suites
```

Widget tests use `sqflite_common_ffi` with the **no-isolate** factory — the
isolate factory never completes under fake-async pumps.

## Build

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```

Install on a device: `flutter install` (or `adb install <apk>`).

## Layout

```
lib/
  data/        app_database (schema), session_repository (CRUD + aggregates), stats (pure)
  models/      session
  services/    reminder_service (notifications), settings_controller, wakelock_service
  ui/          splash, shell (nav), train, timer, history, settings, theme
docs/superpowers/  design spec + implementation plan
```
