# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Primary: the app's author, using it as a personal daily horse-stance (馬步) training tool for their own practice. The intent is to share it with other horse-stance practitioners later (confirmed 2026-11-30: "me first, share later"); that public audience is not yet an operating constraint.

## Product Purpose

Measure and improve how long the user can hold a 馬步. One exercise, one number: the duration of the hold. Success means the user can see their best, their current streak and today's total at a glance, trust that every hold is recorded, and be reminded to practise daily.

## Positioning

A minimal, offline, single-exercise hold timer. It refuses the shape of a gym app: no accounts, no cloud, no programs, no gamification layer around the practice. Its claim is narrow enough that a neighbouring fitness product could not truthfully copy it: the product is the held stance and the seconds, nothing else.

## Operating Context

Used while standing in the stance, with the phone set down or held at a distance and hands unavailable. Screens can sleep mid-hold; the app must keep the hold intact regardless. The phone is offline. A daily evening reminder pulls the user back to practice. Review happens afterward in the history tab: the last seven days as bars, then holds grouped by day.

## Capabilities and Constraints

- Android-only, permanently (confirmed 2026-11-30). Release application id `com.mabu.workout`.
- All data local: SQLite on device, local dates only, no backend and no network permission (binding: confirmed 2026-11-30).
- Free-hold timer: 5-second countdown, drift-free count-up from the real start instant, explicit Done → confirm the duration → Save or Discard. Back during a live hold asks before discarding. The screen stays awake for the hold; a refused wakelock never interrupts the timer.
- Stats: personal best, streak of consecutive days ending today or yesterday, today's total, last-7-days bars in seconds.
- Daily reminder at a user-chosen time, default 18:00, scheduled locally and surviving reboots.
- v1 scope, not confirmed as permanent: a single exercise (no stance library, guided sets or programs), English-only strings, no audio, voice, social sharing or pose detection.
- No state-management framework: constructor injection plus `ListenableBuilder`.

## Brand Commitments

- Name: Mabu Workout (馬步). Launcher label "Mabu Workout".
- The "Lamplit Hall" (燈下武館) identity is the current system: ink ground, warm paper type, one cinnabar seal, celadon for achievement, ruled rather than carded (recorded in `DESIGN.md` and `README.md`). It replaced the earlier "Night Dojo" look so the app reads as Chinese martial arts rather than a gym product.
- Voice: terse English interface copy, no cheerleading.

## Evidence on Hand

- Approved product/design spec: `docs/superpowers/specs/2026-11-16-mabu-workout-design.md`.
- Build plan and spec-conformance log: `docs/superpowers/plans/`.
- A working Flutter app with unit, widget and platform-channel tests under `test/`, plus release build configuration.
- No testimonials, user research, press, benchmarks, pricing or store listing exist. Future work must not fabricate any of these.

## Product Principles

1. One number, no ceremony: the hold and its duration are the whole product.
2. A recorded hold is sacred: saving is explicit and confirmed, deletion is deliberate, nothing disappears silently.
3. The phone is a bystander: the timer survives screen sleep, wakelock refusal and interruption without drifting or stopping.
4. Offline by construction: local database, no accounts, no network permission.
5. Practice over content: best, streak and reminder drive use; no programs or gamification to maintain.

## Accessibility & Inclusion

The approved spec requires body text at least 4.5:1 on the base background. Measured on the ink ground, paper is 15.4:1, muted 8.3:1, cinnabar 4.7:1 and celadon 8.9:1; ink on cinnabar is 4.7:1. No further product-specific accessibility standard has been confirmed.
