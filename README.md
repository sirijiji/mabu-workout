# Mabu Workout (馬步)

A minimal, offline Android app for horse-stance training. Get into your 馬步,
hold it, tap Done — the app remembers every second you stood there.

One exercise, one number: how long you can hold. A bundled Guide explains the
stance, safety and a practical level ladder. No accounts, no cloud, no network
permission. The database lives on the phone.

## Screenshots

| Train | Countdown | New record | History | Guide |
|:---:|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/train.png" width="200" alt="Train tab showing a cinnabar seal with the horse-stance silhouette, unit-labelled best, streak and today totals, a quiet Free hold and Level guidance row, and a large START HOLD button"> | <img src="docs/screenshots/countdown.png" width="200" alt="Five-second countdown reading 5s inside a full cinnabar ring beneath Get into your mabu, with Cancel below"> | <img src="docs/screenshots/record.png" width="200" alt="Hold at 54s in a celadon ring with a NEW RECORD stamp, Best 44s beneath, a muted mabu stance shadow above and Give up and Done buttons"> | <img src="docs/screenshots/history.png" width="200" alt="History tab with the last seven days chart, a day header reading Today, 2m 16s total and six holds each with a unit-labelled duration and a delete icon"> | <img src="docs/screenshots/guide.png" width="200" alt="Guide tab showing Stance and Levels tabs, a horse-stance introduction, the front and side alignment diagram with numbered callouts, and its numbered legend"> |
| Best, streak, today, and the one action | A dim stance cue shows the pose before the hold begins | Passing your best turns the ring celadon | Seven-day chart, local day headings, and visible delete | Stance setup, FAQ and five-level guidance |

## What it does

**Train** - see your best hold, streak and today's total first, then choose
`Free hold` or `Level guidance` on a quiet ruled row with the action. Level
guidance opens a five-level sheet, stores the choice, and shows a compact level
summary with `Change level`; free hold remains the default and never interrupts
an existing flow. The ledger waits on a ruled skeleton instead of flashing
zeros, reflows into three rows at enlarged text so the numbers keep the full
system size, and reads each stat as one spoken label such as "Best, 13 seconds".
START HOLD stays pinned below the scrolling practice at large text.

**The timer** — a 5-second countdown ("Get into your 馬步") with a ring that
drains away, then a drift-free count-up from the moment the hold really began.
The countdown shows a dim 72 px stance cue above the ring so you can settle
into the pose. While the hold runs, the silhouette becomes a full 96 px muted
shadow, stacked above the ring on tall windows and set beside it on short
wide ones. Countdown seconds, hold start and a new record are announced to
TalkBack through live regions, and a failed save stays in the Save dialog with
the frozen duration until you retry, discard or back out. In free hold the
ring fills against your personal best; the instant you pass it the ring turns
celadon and a stamped NEW RECORD mark fades in. In guided mode the target is
shown under the ring and under the countdown, the ring fills toward the level
target (30s per set for Learn the shape, then 1m, 3m, 5m and 15m), and
reaching it turns the ring celadon with a TARGET stamp. A short
haptic marks the hold start and the first record or target. Optional audio cues,
on by default, speak `Hold`, `Halfway`, `Ten seconds`, `Target reached`,
`New record` and `Rest over` at the same clock thresholds; the whole set is six
tiny bundled clips (under 8 KB) played offline, and `Audio cues` in Settings
turns them off without changing haptics. Level 1 runs as a
guided session of three sets: the timer shows `Set N of 3`, every set ends with
the normal explicit Save dialog, and a 45-second rest counts down between sets
with `Skip rest` and `End session`. Levels 2-5 stay one hold. Each saved set is
an ordinary hold, so history and stats need no schema change. After the last
set or `End session` a ruled summary shows sets completed, total hold time,
best set and the next best-hold milestone; `Done` returns to Train. Cancelling
the first set leaves without a summary, and ending during rest keeps sets
already saved. Done freezes the duration and asks `Hold 1m 23s. Save?`;
Discard or the back gesture asks before throwing a hold away. The screen stays
awake for the whole hold; if the OS refuses the wakelock the timer keeps
running anyway.

**History** — the last seven days as bars in seconds (a 40-second day is
visible, not a sliver of a minute), each day's total printed beneath its bar.
Zero days keep the weekday row on one baseline and print no number; above a
1.0 text scale the chart reflows into seven horizontal ruled rows so the
weekday and totals keep the full system text size instead of shrinking into
fixed columns. Holds are grouped under
`Today, 49s total`, `Yesterday, 1m 35s total`, or `Mon 30 Nov, 5m total`
(the year appears only when it is not the current one). Each row carries a
48 px delete target, and long-press also deletes after a confirmation. A fresh
install shows the chart and a short empty message with a Start a hold button.

**Guide** - an offline reference with two tabs and locally generated visual
schemas. **Stance** gives a 5-step setup checklist, a front/side alignment
diagram, a correct-vs-inward knee comparison, safety guidance, 12 FAQ answers
and source credits. **Levels** maps your best hold to a quiet milestone line,
shows five ascending-step figures and lays out five levels: Learn the shape,
First minute, Steady three, Traditional five and Deep practice. Levels are
guidance, not ranks or locked content; long endurance (30-60+ minutes) is a
separate lineage note. Each level row offers `Follow this level`; selecting
one updates the shared choice on Train and marks the row `Following this
level`. The level view separates `Best-hold milestone` from `Following` so a
chosen level never contradicts the best hold. Each generated diagram is a
button with a semantic label, a local legend and a pinch-to-zoom viewer for its
baked callout numbers. The ladder is sourced from
Grandmaster Wong Kiew Kit, Dr. Yang Jwing-Ming / YMAA, Grandmaster Doc-Fai Wong
and beginner safety guides, with the full trail and illustration provenance in
`docs/mabu-stance-guide.md`.

**Settings** - a daily reminder at a time you pick (18:00 by default) and an
`Audio cues` switch, on by default. Rows share a leading icon and one text
spine; at large text the time sits below its label. Tapping the time opens a
flat, ruled 24-hour input dialog in
the same ink and serif as the rest of the app, with a themed dial as a toggle.
On Android 13+ the app asks for notification permission; if you refuse, the
switch falls back to off, nothing is scheduled, and a persistent notice says
notifications are blocked and where to enable them. A scheduling failure shows
its own persistent message with Try again and Dismiss rather than blaming
permission; a failed time change keeps the old time and says so. While a
reminder change is in flight, a progress indicator replaces its leading icon
and the control is disabled against repeated taps. Alarms use the phone's local
IANA timezone, including Android aliases such as `GMT`/`UTC` and fixed-offset
IDs, so the chosen time is the local time. The reminder survives reboots and
app updates.

Every hold is saved locally in SQLite. A streak counts consecutive days ending
today — or ending yesterday, if you have not trained yet today, so the streak
is never broken by the day still in progress.

## Design — "The Lamplit Hall" (燈下武館)

| Token | Value | Used for |
|---|---|---|
| ink | `#171310` | screen background, native launch, icon ground |
| surface | `#221C16` | dialogs, snackbars, ring track |
| hairline | `#3A3127` | decorative 1 px rules, chart baselines, dialog hairlines |
| control hairline | `#7A6A58` | interactive outlines: Give up, off switch, picker fields (3.5:1 / 3.2:1) |
| nav ink | `#12100C` | navigation bar and rail |
| paper / muted | `#F2EADA` / `#B9AC97` | copy and labels (15.4:1 / 8.3:1 on ink) |
| cinnabar | `#D65A3A` | seal, values, ring, the one filled action |
| cinnabar text | `#E07052` | text-only actions on ink and dialog surface |
| celadon | `#8FBF9F` | streak, record ring and stamp, saved check |

Source Serif 4 carries the display, numerals and headings; Noto Sans carries
interface copy and labels; a two-glyph subset of Noto Serif SC
(`assets/fonts/MabuCJK-Subset.ttf`, 3.7 kB) draws 馬步 in copy, prompts and
notifications, see `assets/fonts/FONTS.md`. The cinnabar seal on Train, Splash
and empty History carries the locally generated horse-stance silhouette
(`assets/images/mabu-stance.png`, provenance in `docs/mabu-stance.md`), tinted
cinnabar or muted instead of hanzi. The countdown and running hold show the same
silhouette as a paper-toned shadow. The launcher icon, Android 13 themed layer
and notification small icon all use the stance silhouette as well, with no
Chinese character in any system icon. The page is ruled with hairlines rather than carded,
one filled cinnabar surface is allowed per screen, celadon is reserved for what
is earned, and a tiled paper grain sits over the whole app. On a short window
the seal yields so the ledger and START HOLD stay above the fold. There are no
shadows, gradients or glows, and nothing animates forever. `DESIGN.md` is the
full system.

## Stack

Flutter stable (Material 3 via `material_ui`), sqflite, shared_preferences,
flutter_local_notifications + timezone + flutter_timezone, wakelock_plus. No state-management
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

Release builds are signed with a local keystore, not the debug key. Copy
`android/key.properties.example` to `android/key.properties` (gitignored) and
point `storeFile` at your keystore outside the repository. Release Gradle tasks
fail with an instruction if that file is missing; debug and test builds do not
need it. Changing signing keys later requires uninstalling the old build before
Android will install the new one.

```bash
flutter build apk --release --split-per-abi
# → build/app/outputs/flutter-apk/app-arm64-v8a-release.apk  (modern phones, ~18 MB)
# → build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk
# → build/app/outputs/flutter-apk/app-x86_64-release.apk    (emulators)
adb install build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Use `flutter build appbundle --release` for Play distribution. A universal
`flutter build apk --release` still works when signed, but ships all three ABIs
and is about 53 MB; keep it for emulator convenience only.

The APK carries `applicationId com.mabu.workout`, the label "Mabu Workout", and
the app permissions POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED and VIBRATE.
The only other manifest permission is AndroidX's internal signature-level
`DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`; there is no network permission.

## Layout

```
android/app/src/main/res/    launch themes (ink, light + dark, v31 splash), icons
assets/fonts/                Source Serif 4, Noto Sans, MabuCJK subset + OFL licences
assets/icon/                 source icon (cinnabar seal with the stance silhouette on ink)
assets/images/               tiled paper grain overlay, mabu stance shadow icon
lib/
  content/    stance_guide (offline FAQ, setup, levels, safety, sources)
  data/       app_database (schema, path), session_repository (CRUD + aggregates),
              stats (pure), guide_levels (best-hold milestones)
  models/     session, guided_session_summary
  services/   reminder_service, settings_controller, training_mode_controller,
              wakelock_service
  ui/         splash, shell, train, timer, guided_session, history, guide,
              settings, theme
test/         unit + widget suites, test/support/fakes.dart
docs/mabu-stance-guide.md  research notes, level rationale and source links
docs/screenshots/  release-build screens used in this README
docs/superpowers/  design spec, implementation plan, conformance log
```

## License

Source-available under the [MIT + NO CLAUDE License (MITNC-1.0)](LICENSE),
copyright (c) 2026 sirijiji. Third-party fonts and Flutter packages keep their
own licenses (see `assets/fonts/` and the app's `NOTICES.Z`); the generated
stance silhouette is local work documented in `docs/mabu-stance.md`.
