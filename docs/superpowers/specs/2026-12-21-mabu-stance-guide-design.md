# Mabu Stance Guide and Levels - Design

**Date:** 2026-12-21
**Status:** Approved by user ("ok apply the plan")

## Intent

Mabu Workout currently times holds but does not teach the stance or explain what
a useful progression looks like. Add an offline Guide with an FAQ about the
horse stance, a form checklist, a five-level practice ladder, safety guidance,
and a quiet milestone line derived from the user's personal best.

## Research summary

- Grandmaster Wong Kiew Kit (Shaolin Wahnam) starts beginners around 1 minute
  or 10 breaths, adds 1-2 breaths every 3 sessions, calls 2 minutes after 2-3
  months an achievement, 5 minutes the minimum reasonable attainment (about 3
  months of daily practice for many), and 15 minutes "done well".
- Dr. Yang Jwing-Ming / YMAA describe a 5-minute minimum extended in 5-minute
  steps toward 30-60 minutes in standing-meditation/rooting practice. This is a
  specialist tradition, not a universal beginner requirement.
- Grandmaster Doc-Fai Wong (Choy Li Fut) argues long static holds are not
  necessary: Ng Lun Ma trains stances in brief repeated holds across a long
  form. The Guide must state that schools differ.
- Modern beginner guides agree on short sets (20-30 seconds), higher stance
  first, knees tracking over toes, upright spine, relaxed natural breathing,
  stopping when the shape breaks, and stopping on sharp joint pain or dizziness.
- Traditional sources recommend a competent instructor because alignment
  errors are easy to miss without observation.

## Decisions

- Add a fourth bottom-navigation/rail destination: **Guide** between History
  and Settings. Use `Icons.menu_book_outlined`. The rail is scrollable so four
  destinations fit at 2.0 text scale in landscape.
- Guide has two underline tabs: **Stance** (setup checklist, safety, FAQ,
  sources) and **Levels** (best/next milestone band, five levels, lineage note,
  long-endurance note, safety).
- Levels are informational, never locked content or a rank. Milestone progress
  is derived from the existing best hold inside Guide only; nothing is added to
  Train or the timer.
- Levels:
  1. Learn the shape: 3 x 20-30 seconds, high stance, full rest.
  2. First minute: one clean 1-minute hold, or 3 x 30-45 seconds.
  3. Steady three: one clean 3-minute hold.
  4. Traditional five: one clean 5-minute hold.
  5. Deep practice: one clean 10-15 minute hold.
  Long endurance (30-60+ minutes) is a separate lineage-specific note.
- Milestone mapping from best seconds: under 60 -> level 1, next 1:00;
  under 180 -> level 2, next 3:00; under 300 -> level 3, next 5:00;
  under 900 -> level 4, next 15:00; 900+ -> level 5, no next milestone.
- Copy is plain and evidence-based. Traditional claims are attributed to their
  lineages. The guide is general information, not medical advice, and tells
  users to stop on sharp joint pain, dizziness, or breath-holding.

## Constraints

- Offline, no network permission, no new dependencies, no database migration.
- Lamplit Hall design: ruled sections, serif headings, no cards, 1.5 body line
  height, cinnabar/celadon/paper/muted tokens, one filled cinnabar surface per
  screen.
- Full 2.0 text scale and landscape support with no shrink-to-fit on body copy
  and 48 dp touch targets.
- Existing uncommitted work stays untouched; no git commit is created.

## Non-goals

- Guided set timer, programs, gamified ranks, badges, or locked levels.
- Pose detection or video.
- Clickable external links inside the app; sources are attributed by name in
  the app and fully linked in `docs/mabu-stance-guide.md`.
