# Mabu Stance Guide Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add an offline Guide tab with horse-stance setup, FAQ, safety notes, five practice levels, and a best/next-milestone band.

**Architecture:** Const content lives in `lib/content/stance_guide.dart`; milestone logic in `lib/data/guide_levels.dart`; UI in `lib/ui/guide_screen.dart`; ShellScreen gains a fourth destination and passes the repository to Guide. All content is bundled.

**Tech Stack:** Flutter, material_ui, existing Lamplit Hall theme, widget tests with sqflite_common_ffi.

**Spec:** `docs/superpowers/specs/2026-12-21-mabu-stance-guide-design.md`

## Global Constraints

- Offline; no new dependency, permission, or database change.
- No emojis or em dashes in app copy.
- Lamplit Hall tokens only; no cards/shadows/gradients; one filled cinnabar surface per screen.
- Full 2.0 text scaling and landscape support; 48 dp minimum touch targets.
- No commit or push unless the user asks.

## Review Focus

- Best hold exactly on a threshold (60, 180, 300, 900) must advance to the next level, not stay behind.
- Tapping a Guide tab destination must not lose Train/History/Settings state.
- Four rail destinations at 2.0 text scale in landscape must not overflow.
- FAQ rows must expose expanded state and read answer text at 2.0 scale.
- Guide milestone band must not flash false 0:00 while the best query is pending.

## Tasks

### Task 1: Content and milestone logic

**Files:** Create `lib/content/stance_guide.dart`, `lib/data/guide_levels.dart`, `test/guide_levels_test.dart`.

**Interfaces:** `milestoneForBest(int bestSeconds) -> GuideMilestone` with `levelNumber`, `levelName`, `nextLevelNumber`, `nextTargetSeconds`; const lists `stanceFaq`, `stanceSetupSteps`, `stanceLevels`, `guideSources`, strings `stanceIntro`, `lineageNote`, `longEnduranceNote`, `safetyNote`.

- [ ] Write failing tests for boundaries 0, 59, 60, 179, 180, 299, 300, 899, 900 and 3600, plus content counts (5 levels, 12 FAQ entries).
- [ ] Run `flutter test test/guide_levels_test.dart` and watch failures.
- [ ] Add content and milestone helper.
- [ ] Run the test to verify pass.

### Task 2: Guide screen

**Files:** Create `lib/ui/guide_screen.dart`, `test/guide_screen_test.dart`.

**Interfaces:** `GuideScreen({super.key, required SessionRepository repo})` listening to repo changes; tabs `Stance` and `Levels`; `Key('guide-faq-<index>')` optional, text labels for tests.

- [ ] Write failing widget tests: renders Stance intro/setup; expands FAQ answer; Levels tab shows all five levels and lineage/long-endurance notes; best 0:00 -> next 1:00; best 125 -> next 3:00; best 900 -> no next milestone; 2.0 phone and 360 landscape no overflow and scrollable; semantics header and FAQ expanded state.
- [ ] Run them and watch failures.
- [ ] Implement `GuideScreen` using Lamplit Hall styling and existing `ErrorNotice`-free ruled sections; use `TabBar` + `TabBarView`, `ListView` per tab, `ExpansionTile` FAQ rows wrapped in hairlines, and a ruled milestone band with a loading placeholder.
- [ ] Run Guide tests to verify pass.

### Task 3: Shell navigation and rail

**Files:** Modify `lib/ui/shell_screen.dart`, `test/shell_test.dart`, `test/adaptivity_test.dart`.

**Interfaces:** four destinations `Train`, `History`, `Guide`, `Settings`; IndexedStack index 2 is `GuideScreen(repo: widget.repo)`; rail `scrollable: true`.

- [ ] Write failing tests: Guide tab opens Guide; tab state survives switching; four rail destinations include Guide and no overflow at 360 landscape / 2.0 text scale.
- [ ] Run tests and watch failures.
- [ ] Add destination, screen, and rail scroll.
- [ ] Run shell/adaptivity tests to verify pass.

### Task 4: Docs and verification

**Files:** Create `docs/mabu-stance-guide.md`; modify `DESIGN.md`, `README.md`, `docs/screenshot` only if needed.

- [ ] Write the research/source document with links and lineage caveats.
- [ ] Update design/README navigation and Guide documentation.
- [ ] Run `dart format lib test`, `flutter analyze`, full `flutter test`.
- [ ] Build `flutter build apk --release --split-per-abi`; verify emulator at 1.0 and 2.0 text scale in portrait/landscape; restore emulator.
