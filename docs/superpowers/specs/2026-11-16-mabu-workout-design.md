# Mabu Workout (馬步) — Design

**Date:** 2026-11-16
**Status:** Approved (approach A picked by user)
**Visual revision:** 2026-11-16 — user rejected the initial flat-red M3 look; app now uses the "Night Dojo" system (below).

## Intent & why

A minimal, offline Android fitness app for horse-stance (馬步 *mabu*) training.
Instead of classic workouts, the single exercise is *holding the mabu stance*.
The core metric: **how many minutes the user can hold the stance** — tracked,
improved, and reminded daily.

## Goals

- Free-hold timer: start → hold → tap when done → duration saved
- Personal best, current streak, today's total, always visible
- History: every hold by day + last-7-days minutes bar chart
- Daily reminder at a user-set time
- Branded splash screen (native launch splash + short in-app splash)
- Flutter, Android-first, fully offline, no account, no backend

## Non-goals (v1)

- Multiple stances, guided sets, 30-day programs (can layer on later)
- Pose detection / camera form checking
- Voice coach / TTS, sounds, social sharing, accounts/cloud sync
- Localization infrastructure (English-only hardcoded strings)

## Anti-goals (failure even if it works)

- Feeling like a generic gym app with cluttered setup flows
- Losing a recorded hold (save must be explicit and confirmed)
- Timer drifting or stopping when the screen sleeps mid-hold

## Approaches considered

| | Approach | Verdict |
|---|---|---|
| **A** | **Free hold stopwatch** — measure whatever the user holds, log it. Personal best + streak motivate | ✅ **Picked** — matches "minimal" and the named metric exactly |
| B | Guided sets (e.g. 3 × 1 min with rest) | Rejected: extra configuration screen, not asked for |
| C | 30-day progressive program | Rejected: content authoring + gamification = not minimal |
| D | Reuse the prior MabuFit codebase | Rejected: it's a 9-phase, 14-stance app on another machine; this is a fresh minimal app. Its patterns (splash flow, notification service, sqflite, widget-test pitfalls) are reused as knowledge only |

## Locked decisions

- **Name:** Mabu Workout — dir `mabu_workout`, project name `mabu_workout`, app id `com.mabu.workout`, launcher label "Mabu Workout"
- **Stack:** Flutter stable (Android-only platform target), Material 3, seed color deep martial red `Color(0xFFC62828)`
- **State:** no state-management framework — constructor injection + `ListenableBuilder`; screens take dependencies as constructor params so widget tests can inject fakes
- **Data:** sqflite database `mabu_workout.db`, single table `sessions`; dates as local-timezone `'yyyy-MM-dd'` strings (never UTC); `seconds > 0` enforced
- **Stats:** pure functions in `lib/data/stats.dart` — `formatDuration`, `lastNDates`, `computeStreak`; streak = consecutive days with ≥1 hold, ending today if today has one, else yesterday
- **Reminder:** `flutter_local_notifications` + `timezone`, fixed notification id `1`, daily `zonedSchedule`, default 18:00; permission denied → toggle reverts with a snackbar; gradle desugaring enabled
- **Wakelock:** `wakelock_plus` behind a `WakelockService` interface (injectable fake in tests); enabled on hold start, released on stop/dispose
- **Timer:** 5-second "get into your 馬步" countdown, then a drift-free count-up (elapsed computed from start `DateTime`, not tick counting); Done → confirm dialog → Save or Discard; quitting during countdown saves nothing
- **Splash:** `flutter_native_splash` for the launch frame + a 2-second in-app splash that preloads the DB/preferences, then navigates
- **Navigation:** shell with `NavigationBar` (Train / History / Settings) in an `IndexedStack`; timer opens as a full-screen route; Train tab reloads stats when the timer route pops
- **Deletions:** long-press a history entry → confirm dialog → delete

## UI sketch

```
Splash (2 s)          TRAIN tab                TIMER (full-screen route)
┌────────────┐  ┌──────────────────────┐   ┌──────────────────────┐
│            │  │  Best     Streak  Today│   │   Get ready… 5       │
│    馬步     │  │  4:32     6 d     3:10 │   │        ↓             │
│ Mabu       │  │                      │   │      ⭕ 3:24         │  ← ring vs
│ Workout    │  │   ┌──────────────┐   │   │                      │    personal
│            │  │   │  START HOLD  │   │   │  [ Done ] [ Give up ]│    best
└────────────┘  │   └──────────────┘   │   └──────────────────────┘
                │ [Train] [History] [Settings] │
                └──────────────────────┘   HISTORY: 7-day bars + day groups
                                           SETTINGS: reminder toggle + time
```

## What's left to the builder

- Exact widget composition, spacing, and micro-copy (English, terse)
- Bar-chart rendering (custom `SizedBox`/`Container` bars — no chart library)
- Icon artwork (stretch: red tile + white 馬步; acceptable fallback: plain red tile)

## Visual revision — Night Dojo (2026-11-16, user-directed)

Replaces the initial Material-3 seeded-red theme. Tokens live in `lib/ui/theme.dart`.

- **Palette:** base `#0F172A`, surface/cards `#1F2937`, hairline border `#374151`,
  primary **ember `#F97316`** (on-primary `#0F172A`), success **green `#22C55E`**,
  text `#F8FAFC`, muted `#CBD5E1`
- **Typography:** Barlow Condensed 600/700 for display/timer numerals and headings,
  Barlow 400/500/600 for UI (bundled OFL fonts in `assets/fonts/`, offline)
- **Components:** zero-elevation cards with 1 px hairline borders and 18 px radius;
  stadium (pill) primary CTA; nav bar `#111C30` with ember-tinted active indicator;
  ring timer with rounded ember stroke on a surface track
- **Brand assets:** launcher icon = dark navy tile + ember 馬步; native splash
  background `#0F172A`
- **Motion:** 200–300 ms state transitions only; no infinite spinners (a determinate
  empty ring is used before any best exists)
- **Accessibility:** 4.5:1 body contrast on `#0F172A` (text `#F8FAFC` ≈ 13:1);
  ember `#F97316` reserved for large numerals/CTAs (≥18 pt / large-text contrast)
