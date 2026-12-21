# Audio Cues Design

## Intent

Make each hold easier without looking at the phone. The phone sits on the floor
while the user holds the stance; short spoken cues mark the moments that matter
so the eyes can stay on posture and the hands stay free. The app stays offline,
minimal and quiet: no music, no coaching chatter, no accounts.

## Goals

- Six locally bundled voice cues: `Hold`, `Halfway`, `Ten seconds`,
  `Target reached`, `New record`, `Rest over`.
- Play only during an active hold or guided rest, once per hold.
- One `Audio cues` switch in Settings, on by default, persisted.
- Keep the added package size as small as possible: total audio under 8 KB and
  no new Flutter or Android dependency.

## Non-goals

- Spoken countdown, spoken timer readout, background service cues, alarms,
  audio focus ducking, custom voice or language selection.
- Motivation phrases, breath coaching, or pose detection.
- Replacing the existing haptics.

## Constraints

- Offline by construction; no network permission and no runtime TTS engine.
- English-only, terse copy. Every duration stays unit-explicit elsewhere.
- Best effort: a failed load or play never interrupts a hold.
- Existing v1 "no audio, voice" line is revised to allow these optional short
  cues; no music or spoken coaching is added.
- Changes stay uncommitted and unpushed.

## Approaches Considered

1. **Haptic pacing only.** Smallest change, but a phone on a mat or floor can
   swallow vibration and a buzz cannot say which moment it marks. Rejected for
   the stated goal of making holds easier at a distance.
2. **Bundled compressed voice cues via Android SoundPool (chosen).** Six short
   Windows SAPI-generated clips trimmed of silence and encoded as mono Opus at
   8 kbps, 16 kHz, 20 ms frames. A small Kotlin method channel preloads them
   into `SoundPool`; no plugin dependency, no permissions, total audio under
   8 KB.
3. **Runtime Android TextToSpeech.** No bundled files, but voice quality,
   latency and availability vary by phone and can fail silently. Rejected.

## Behaviour

- **Hold**: fires when the 5-second countdown ends and the hold begins.
- **Halfway**: guided mode at half the level target; free mode at half the
  current personal best when a best exists.
- **Ten seconds**: guided mode 10 seconds before the target; free mode 10
  seconds before the personal best when the best is greater than 10 seconds.
- **Target reached** / **New record**: at the same instant as the existing
  celadon haptic, guided target or free personal-best record respectively.
- **Rest over**: when guided rest reaches zero and the next set starts. Manual
  `Skip rest` does not fire it.
- If two thresholds cross on the same tick (for example a 20-second best makes
  halfway and ten seconds coincide), both are marked sent but only the more
  urgent `Ten seconds` plays.
- Each cue fires once per hold even if a tick is missed or the clock jumps.
- With `Audio cues` off, no audio channel call is made; haptics are unchanged.

## Settings

- SharedPreferences key `audio_cues_enabled`, default `true`.
- A second ruled `SwitchListTile` under the reminder rows:
  title `Audio cues`, subtitle `Short spoken cues during a hold`,
  icon `Icons.volume_up_outlined`.
- Wiring: `SettingsController` -> `ShellScreen` -> `TrainScreen` ->
  `TimerScreen` and `GuidedSessionScreen`. The value is read when a hold
  starts; changing it in Settings affects the next hold.

## Audio Production

- Source: Windows SAPI `Microsoft Zira Desktop`, rate -1.
- Encode: trim start and end silence, mono, 16 kHz, OGG Opus 8 kbps, voip mode,
  20 ms frames. Files live in `android/app/src/main/res/raw/<name>.ogg`.
- Script: `tool/generate_audio_cues.ps1` regenerates the clips.
- Android plays them via `SoundPool.load(this, R.raw.<name>, 1)` with
  `USAGE_MEDIA`, `CONTENT_TYPE_SPEECH`, max 2 streams.
- Channel: `com.mabu.workout/audio_cues`, method `play`, argument
  `{"cue": "<name>"}`.

## Components

- `lib/services/audio_cue_service.dart`: `AudioCue` enum, `AudioCuePlayer`
  interface, `AudioCueServiceImpl` method-channel player that swallows failures.
- `lib/ui/timer_screen.dart`: injectable player and enabled flag, threshold
  latches, cue calls.
- `lib/ui/guided_session_screen.dart`: injectable player and enabled flag,
  rest-over cue, forwards both to each `TimerScreen`.
- `lib/ui/settings_screen.dart`, `lib/services/settings_controller.dart`:
  switch and persisted preference.
- `lib/ui/train_screen.dart`, `lib/ui/shell_screen.dart`: pass the setting and
  optional test player down.
- `android/app/src/main/kotlin/com/mabu/workout/MainActivity.kt`: SoundPool
  preload and channel handler, release on destroy.

## Review Focus

- A cue channel failure or missing asset must never pause, drift or crash a
  hold.
- Threshold coincidence and clock jumps must not double-fire or skip the
  urgent cue.
- Toggling audio off must leave the existing hold and record haptics working.
- A regenerated clip set must stay within the size budget and decode cleanly.
- Settings layout must not overflow at 2.0 text scale with the added row.
