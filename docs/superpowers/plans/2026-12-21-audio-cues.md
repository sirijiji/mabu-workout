# Audio Cues Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add optional short bundled voice cues at key hold moments without adding a Flutter dependency or meaningful package size.

**Architecture:** Six mono Opus clips under 8 KB total are preloaded by Android `SoundPool` in `MainActivity` behind a `MethodChannel`. Dart owns timing and the persisted `Audio cues` switch; every cue is best-effort and fired from the existing drift-free clock checks.

**Tech Stack:** Flutter 3.50, Dart 3.14, Kotlin, Android SoundPool, SharedPreferences, ffmpeg/Windows SAPI only for regenerating assets.

**Spec:** `docs/superpowers/specs/2026-12-21-audio-cues-design.md`

## Global Constraints

- Offline, no network permission, no runtime TTS.
- No new Flutter or Android dependency.
- Total bundled audio under 8 KB.
- Cues are best effort and never interrupt a hold.
- Existing haptics unchanged.
- Changes remain uncommitted and unpushed.

## Review Focus

- Missing plugin or failed load must not interrupt or drift a hold.
- Coinciding halfway and ten-second thresholds play only `Ten seconds` and both latches close.
- Audio off leaves haptics working.
- Regenerated audio stays under budget and decodes.
- Settings at 2.0 text scale does not overflow with the new row.

---

### Task 1: Bundle six tiny OGG Opus cues

**Files:**
- Create: `tool/generate_audio_cues.ps1`
- Create: `android/app/src/main/res/raw/hold.ogg`, `halfway.ogg`, `ten_seconds.ogg`, `target_reached.ogg`, `new_record.ogg`, `rest_over.ogg`
- Test: `test/assets_test.dart`

**Interfaces:**
- Produces: asset files at `android/app/src/main/res/raw/<cue>.ogg` where `<cue>` matches `AudioCue` names.

- [ ] **Step 1: Write the failing asset test** in `test/assets_test.dart` for the six files under `android/app/src/main/res/raw/` (OggS header and total below 8 KB).
- [ ] **Step 2: Run `flutter test test/assets_test.dart`** and confirm the new test fails because the files are missing.
- [ ] **Step 3: Generate the clips** with `tool/generate_audio_cues.ps1`: Windows SAPI `Microsoft Zira Desktop`, rate -1, phrases `Hold`, `Halfway`, `Ten seconds`, `Target reached`, `New record`, `Rest over`; trim start/end silence with ffmpeg, mono, 16 kHz, `libopus`, 8 kbps, `-application voip -frame_duration 20`, into `android/app/src/main/res/raw/<name>.ogg`.
- [ ] **Step 4: Run `flutter test test/assets_test.dart`**. Expected: PASS, total below 8192 bytes.
- [ ] **Step 5: Verify decode** with `ffmpeg -v error -i assets/audio/<name>.ogg -f null -` for each file; expect no errors and each duration about 0.5 to 1.0 s.

### Task 2: Persist and expose the Audio cues switch

**Files:**
- Modify: `lib/services/settings_controller.dart`
- Modify: `lib/ui/settings_screen.dart`
- Test: `test/settings_controller_test.dart`, `test/settings_screen_test.dart`

**Interfaces:**
- Produces: `bool SettingsController.audioCuesEnabled` (default `true`) and `Future<void> SettingsController.setAudioCuesEnabled(bool value)`.
- Settings row: `SwitchListTile` key `Key('audio-cues-switch')`, title `Audio cues`, subtitle `Short spoken cues during a hold`, icon `Icons.volume_up_outlined`.

- [ ] **Step 1: Write failing controller tests**: default is `true`; `setAudioCuesEnabled(false)` sets `false` and persists `audio_cues_enabled=false`; `setAudioCuesEnabled(true)` persists `true` and notifies listeners.
- [ ] **Step 2: Run `flutter test test/settings_controller_test.dart`**. Expected: compile failure / missing members.
- [ ] **Step 3: Implement** `_kAudioCues = 'audio_cues_enabled'`, field initialized `prefs.getBool(_kAudioCues) ?? true`, getter, async setter persisting then notifying.
- [ ] **Step 4: Run the controller tests**. Expected: PASS.
- [ ] **Step 5: Write failing widget tests**: the row is present and its switch is on by default; tapping it turns `audioCuesEnabled` off and persists; reminder switch behavior is unchanged. Update existing `find.byType(Switch)` usages to target the reminder switch key or the specific `SwitchListTile`.
- [ ] **Step 6: Implement the second ruled `SwitchListTile`** in `SettingsScreen` below the reminder/time rows, with the same horizontal padding and text style pattern as the reminder row.
- [ ] **Step 7: Run `flutter test test/settings_screen_test.dart`**. Expected: PASS, including 2.0 text scale tests with the new row.

### Task 3: Dart audio cue service

**Files:**
- Create: `lib/services/audio_cue_service.dart`
- Modify: `test/support/fakes.dart` (add `FakeAudioCuePlayer`)
- Test: `test/audio_cue_service_test.dart`

**Interfaces:**
- Produces:
  - `enum AudioCue { hold, halfway, tenSeconds, targetReached, newRecord, restOver }`
  - `String AudioCue.assetName` mapping: `hold`, `halfway`, `ten_seconds`, `target_reached`, `new_record`, `rest_over`.
  - `abstract interface class AudioCuePlayer { Future<void> play(AudioCue cue); }`
  - `class AudioCueServiceImpl implements AudioCuePlayer` using `MethodChannel('com.mabu.workout/audio_cues')`, method `play`, argument `{'cue': cue.assetName}`; catches all errors.
  - `FakeAudioCuePlayer` with `final List<AudioCue> played = [];` and optional `bool throwOnPlay = false`.

- [ ] **Step 1: Write failing service tests**: all six `assetName` values; `play` sends the exact channel, method and argument; when the channel throws `PlatformException` the future completes normally.
- [ ] **Step 2: Run `flutter test test/audio_cue_service_test.dart`**. Expected: missing library fails.
- [ ] **Step 3: Implement the service and fake**. Use `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler` in tests.
- [ ] **Step 4: Run the service tests**. Expected: PASS.

### Task 4: Android SoundPool channel

**Files:**
- Modify: `android/app/src/main/kotlin/com/mabu/workout/MainActivity.kt`

**Interfaces:**
- Consumes: channel name and cue names from Task 3; Android resources from Task 1 `R.raw.<name>`.
- Produces: channel method `play` returns `true` when the cue id exists and `play` returns a stream id, else `false`.

- [ ] **Step 1: Implement** `configureFlutterEngine`: build `SoundPool` with `maxStreams = 2`, `USAGE_MEDIA`, `CONTENT_TYPE_SPEECH`; load the six `R.raw` resources; register `MethodChannel`; on `play` read string argument `cue`, look up id, call `play(id, 1f, 1f, 1, 0, 1f)`, return whether it started. Release the pool in `onDestroy`.
- [ ] **Step 2: Build a debug APK** with `flutter build apk --debug`. Expected: Kotlin compiles and `resources.arsc`/resources include the six raw audio files.
- [ ] **Step 3: Confirm on emulator later** (Task 7) with logcat free of `SoundPool` load errors and no `MissingPluginException`.

### Task 5: Timer cue timing

**Files:**
- Modify: `lib/ui/timer_screen.dart`
- Test: `test/timer_screen_test.dart`

**Interfaces:**
- Consumes: `AudioCue`, `AudioCuePlayer`, `AudioCueServiceImpl`.
- Produces: `TimerScreen({..., AudioCuePlayer? audioCues, bool audioCuesEnabled = true})`.

- [ ] **Step 1: Write failing widget tests** with `FakeAudioCuePlayer`:
  - Free hold with best 44: start plays `hold`; at 22 s `halfway`; at 34 s `tenSeconds`; at 45 s `newRecord`; each once.
  - Guided Level 2 (60 s target): `hold` at start, `halfway` at 30 s, `tenSeconds` at 50 s, `targetReached` at 60 s, never `newRecord`.
  - First hold with no best: only `hold` and `newRecord` (at 1 s).
  - Best 20 s: at 10 s only `tenSeconds` plays (coinciding halfway), never `halfway`.
  - `audioCuesEnabled: false`: no cues played; haptic channel still receives selection and record impacts.
- [ ] **Step 2: Run `flutter test test/timer_screen_test.dart`**. Expected: new tests fail; injection/parameters missing.
- [ ] **Step 3: Implement**: optional player default `AudioCueServiceImpl`; helper `_playCue` catching errors; latches `_halfwayCueSent`, `_tenSecondsCueSent` alongside `_recordCueSent`; compute integer thresholds from guided target or `_best`; mark crossed latches before choosing one cue (ten seconds over halfway); play hold with the start haptic and target/record with the existing record haptic. Reset nothing because a screen instance is one hold.
- [ ] **Step 4: Run `flutter test test/timer_screen_test.dart`**. Expected: PASS.

### Task 6: Guided rest and wiring from Train/Settings

**Files:**
- Modify: `lib/ui/guided_session_screen.dart`
- Modify: `lib/ui/train_screen.dart`
- Modify: `lib/ui/shell_screen.dart`
- Test: `test/guided_session_test.dart`, `test/train_screen_test.dart`

**Interfaces:**
- `GuidedSessionScreen({..., AudioCuePlayer? audioCues, bool audioCuesEnabled = true})` forwards both to each `TimerScreen` and plays `AudioCue.restOver` only when rest reaches zero.
- `TrainScreen({..., SettingsController? settings, AudioCuePlayer? audioCues})`; reads `settings?.audioCuesEnabled ?? true` at hold start and passes it plus the player to `GuidedSessionScreen` and `TimerScreen`.
- `ShellScreen` passes `settings: widget.controller` to `TrainScreen`.

- [ ] **Step 1: Write failing guided tests**: after completing a set, advancing the full 45 s rest plays `restOver` once just before the next set; tapping `Skip rest` plays no `restOver`. Pass `FakeAudioCuePlayer` to `GuidedSessionScreen`.
- [ ] **Step 2: Implement rest cue and parameter forwarding** in `GuidedSessionScreen`; in `_tickRest` when remaining is zero and next set exists, play before `_runSet(next)` using a throwing-safe helper.
- [ ] **Step 3: Run `flutter test test/guided_session_test.dart`**. Expected: PASS.
- [ ] **Step 4: Write failing wiring test** in `train_screen_test.dart`: with `SettingsController` and `FakeAudioCuePlayer`, starting a free hold plays `hold` when enabled; after `setAudioCuesEnabled(false)`, a new hold plays nothing.
- [ ] **Step 5: Implement wiring** in `TrainScreen` and `ShellScreen`.
- [ ] **Step 6: Run `flutter test test/train_screen_test.dart test/shell_test.dart`**. Expected: PASS.

### Task 7: Docs and full verification

**Files:**
- Modify: `PRODUCT.md`, `README.md`, `DESIGN.md`

- [ ] **Step 1: Update docs**: `PRODUCT.md` capability list adds optional audio cues (on by default, six cues, switch in Settings) and revises the v1 "no audio, voice" scope line to "no music, coaching or full spoken readout". `README.md` timer and Settings paragraphs describe cues and the switch. `DESIGN.md` Settings and timer sections mention the row and cue timing.
- [ ] **Step 2: Format, analyze, test**: `dart format lib test`; `flutter analyze`; `flutter test --reporter compact`. Expected: no issues, all tests pass.
- [ ] **Step 3: Build release split APKs** with `flutter build apk --release --split-per-abi`; record size change versus the previous arm64 19.78 MB.
- [ ] **Step 4: Emulator check**: install x86_64 release APK; verify Settings shows the Audio cues row at 1.0 and 2.0 text scale, toggle persists across restart, a free hold and guided rest produce no `SoundPool` errors or `MissingPluginException` in logcat, and existing haptics logic still runs. Restore font scale 1.0, Free hold, Train tab.
- [ ] **Step 5: Check `git status --short`**; leave everything uncommitted and unpushed.
