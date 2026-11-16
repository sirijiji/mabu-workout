# Mabu Workout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A minimal offline Android app that times free mabu (horse stance) holds, logs them, shows best/streak/history, and sends a daily reminder.

**Architecture:** Three-layer single app: pure stats functions → `SessionRepository` over sqflite → screens built with constructor injection (no state-management framework). The timer is a full-screen route with a 5 s get-ready countdown then a drift-free count-up; wakelock and reminders sit behind injectable service interfaces so every screen is widget-testable with fakes.

**Tech Stack:** Flutter stable (Android-only target), Material 3, sqflite, shared_preferences, flutter_local_notifications + timezone, wakelock_plus, flutter_native_splash. Dev: sqflite_common_ffi, flutter_test.

**Spec:** `docs/superpowers/specs/2026-11-16-mabu-workout-design.md`

## Global Constraints

- Project: `flutter create --org com.mabu --project-name mabu_workout --platforms android .` in `C:\Users\Utilisateur\work\mabu_workout`; launcher label "Mabu Workout"
- Material 3 on; seed color `Color(0xFFC62828)`; one shared theme in `lib/ui/theme.dart`
- English-only hardcoded strings; no l10n infrastructure in v1
- Local dates only: `'yyyy-MM-dd'` built from local time (pad month/day to 2 digits); never use UTC datetimes for day grouping
- `Session.seconds` must be `> 0` — repository rejects/ignores zero holds
- Database file `mabu_workout.db`; notification id constant `1` (name it `reminderNotificationId`)
- Reminder default time 18:00; persisted keys: `reminder_enabled`, `reminder_hour`, `reminder_minute`
- No state-management framework: dependencies passed via constructors; `ListenableBuilder` for listening
- TDD per task: failing test → minimal code → pass → commit (`feat:`/`chore:` style); run `flutter analyze` before every commit — it must stay clean
- Widget tests must use `sqflite_common_ffi` (`databaseFactory = databaseFactoryFfi`) — the default sqflite method-channel factory fails in tests (known pitfall from the prior MabuFit build)

## Review Focus

1. Fresh install, zero sessions — Train shows best `0:00`/streak `0`/today `0:00`, History shows an empty-state message; nothing throws. *(Test in Task 6 and Task 7.)*
2. Two holds on the same day — today's total is the sum, the day appears once in the 7-day bars and once as a history group. *(Tests in Task 3.)*
3. Quitting during the get-ready countdown — no session row is written and wakelock is released. *(Test in Task 5.)*
4. Streak gaps — holds Mon+Wed with today Thu → `0`; Mon+Tue with today Wed → `2`; today-without-yesterday still counts. *(Tests in Task 2.)*
5. Notification permission denied — the toggle reverts to off, nothing is scheduled, no crash. *(Test in Task 8.)*

---

### Task 0: Scaffold, theme, docs committed

**Files:**
- Create: everything `flutter create` generates under `mabu_workout/`
- Create: `lib/ui/theme.dart`
- Modify: `pubspec.yaml` (dependencies below), `android/app/src/main/AndroidManifest.xml` (label)
- Delete: `lib/main.dart` default counter body (replaced), `test/widget_test.dart` (replaced in Task 4)

**Interfaces:**
- Produces: `MabuTheme.light` — `ThemeData` with `useMaterial3: true`, `colorScheme: ColorScheme.fromSeed(seedColor: Color(0xFFC62828))`.

- [ ] **Step 1: Verify toolchain**

Run: `flutter --version`
Expected: Flutter stable ≥ 3.24, Android toolchain installed.

- [ ] **Step 2: Scaffold**

Run in `mabu_workout/`: `flutter create --org com.mabu --project-name mabu_workout --platforms android .`
Then `git init` and commit the docs + scaffold: `git add -A && git commit -m "chore: scaffold flutter app + design docs"`.

- [ ] **Step 3: Add dependencies** to `pubspec.yaml` (floors; bump to latest stable within the major):

```yaml
dependencies:
  sqflite: ^2.4.0
  shared_preferences: ^2.3.0
  flutter_local_notifications: ^18.0.0
  timezone: ^0.10.0
  wakelock_plus: ^1.2.0
dev_dependencies:
  sqflite_common_ffi: ^2.3.0
  flutter_native_splash: ^2.4.0
```

Run: `flutter pub get` — Expected: resolves cleanly.

- [ ] **Step 4: Theme + placeholder shell**

`lib/ui/theme.dart` exports `MabuTheme.light` per Interfaces. Replace `lib/main.dart` with a `MaterialApp(theme: MabuTheme.light, home: Scaffold(body: Center(child: Text('Mabu Workout'))))`. Set `android:label="Mabu Workout"` in `AndroidManifest.xml`. Delete `test/widget_test.dart` for now.

- [ ] **Step 5: Verify**

Run: `flutter analyze && flutter test`
Expected: `No issues found!`, tests pass (no tests yet).

- [ ] **Step 6: Commit**

```bash
git add -A && git commit -m "feat: scaffold, theme, app label"
```

### Task 1: Session model, database, repository CRUD

**Files:**
- Create: `lib/models/session.dart`, `lib/data/app_database.dart`, `lib/data/session_repository.dart`
- Test: `test/session_repository_test.dart`

**Interfaces:**
- Produces:
  - `class Session { final int? id; final String date; final int startedAt; final int seconds; const Session({this.id, required this.date, required this.startedAt, required this.seconds}); Map<String, Object?> toMap(); static Session fromMap(Map<String, Object?> m); }` — `date` is `'yyyy-MM-dd'` local, `startedAt` is epoch ms, table columns `id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT, startedAt INTEGER, seconds INTEGER`
  - `class AppDatabase { AppDatabase({String? path, DatabaseFactory? factory}); Future<sqflite.Database> get database; }` — `path == null` → in-memory (tests); `factory == null` → `sqflite.databaseFactory`
  - `class SessionRepository { SessionRepository(AppDatabase db); Future<Session> insert({required int seconds, required DateTime startedAt}); Future<List<Session>> allSessions(); Future<void> delete(int id); }` — `insert` derives `date` from `startedAt` locally, throws `ArgumentError` if `seconds <= 0`; `allSessions()` newest first (by `startedAt DESC`)

- [ ] **Step 1: Write the failing test** (`test/session_repository_test.dart`)

```dart
// setUp: databaseFactory = databaseFactoryFfi; repo = SessionRepository(AppDatabase());
test('inserts and reads back newest first', () async {
  await repo.insert(seconds: 60, startedAt: DateTime(2026, 11, 15, 8));
  await repo.insert(seconds: 90, startedAt: DateTime(2026, 11, 16, 7, 30));
  final all = await repo.allSessions();
  expect(all.length, 2);
  expect(all.first.seconds, 90);
  expect(all.first.date, '2026-11-16');
});
test('rejects zero hold', () async {
  expect(() => repo.insert(seconds: 0, startedAt: DateTime(2026, 11, 16)), throwsArgumentError);
});
test('delete removes row', () async { /* insert 1, delete its id, expect allSessions empty */ });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/session_repository_test.dart`
Expected: FAIL (files/classes don't exist yet — compile error counts as the failure).

- [ ] **Step 3: Implement** the three files exactly per Interfaces. Schema + `INSERT OR IGNORE`-free simple inserts; `onCreate` runs `CREATE TABLE sessions(...)` version 1.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/session_repository_test.dart` — Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: session model, sqflite database, repository crud"
```

### Task 2: Pure stats functions

**Files:**
- Create: `lib/data/stats.dart`
- Test: `test/stats_test.dart`

**Interfaces:**
- Produces:
  - `String formatDuration(int seconds)` — `272 → '4:32'`, `0 → '0:00'`
  - `List<String> lastNDates(DateTime today, int n)` — oldest → newest local `'yyyy-MM-dd'`, `n` entries
  - `int computeStreak(Set<String> dates, DateTime today)` — consecutive days ending today if today ∈ dates else ending yesterday; empty set → 0; gap → 0

- [ ] **Step 1: Write the failing test**

```dart
test('formatDuration', () { expect(formatDuration(272), '4:32'); expect(formatDuration(0), '0:00'); });
test('lastNDates', () { expect(lastNDates(DateTime(2026, 11, 16), 7).length, 7); expect(lastNDates(DateTime(2026, 11, 16), 7).last, '2026-11-16'); expect(lastNDates(DateTime(2026, 11, 16), 7).first, '2026-11-10'); });
test('streak ends today when today trained', () {
  expect(computeStreak({'2026-11-15', '2026-11-16'}, DateTime(2026, 11, 16)), 2);
});
test('streak ends yesterday when today not trained', () {
  expect(computeStreak({'2026-11-14', '2026-11-15'}, DateTime(2026, 11, 16)), 2);
});
test('gap breaks streak', () { expect(computeStreak({'2026-11-09', '2026-11-11'}, DateTime(2026, 11, 16)), 0); });
test('empty', () { expect(computeStreak({}, DateTime(2026, 11, 16)), 0); });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/stats_test.dart` — Expected: FAIL.

- [ ] **Step 3: Implement** `lib/data/stats.dart` — pure functions, no imports beyond `dart:math` if needed. Streak loop: start day = today (or yesterday if today absent), step back day by day while formatted date ∈ set.

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/stats_test.dart` — Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: duration formatting, date range, streak computation"
```

### Task 3: Repository aggregate queries

**Files:**
- Modify: `lib/data/session_repository.dart`
- Test: `test/session_repository_test.dart` (add tests)

**Interfaces:**
- Consumes: `lastNDates`, `computeStreak` from Task 2; `SessionRepository` from Task 1.
- Produces:
  - `Future<int> bestSeconds()` — max seconds, 0 if empty
  - `Future<int> todaySeconds()` — sum of seconds where date == today local, 0 if empty
  - `Future<int> streakDays()` — `computeStreak` over all distinct session dates
  - `Future<List<DayTotal>> lastNDayTotals(int n)` — `class DayTotal { final String date; final int seconds; final int count; }`, oldest → newest, zero-days included with seconds 0
  - `Future<Map<String, List<Session>>> groupedByDay()` — newest day first

- [ ] **Step 1: Write the failing tests**

```dart
// All dates relative to DateTime.now() — todaySeconds() compares against the real local today.
test('two holds same day sum once in totals', () async {
  final now = DateTime.now();
  await repo.insert(seconds: 60, startedAt: DateTime(now.year, now.month, now.day, 8));
  await repo.insert(seconds: 90, startedAt: DateTime(now.year, now.month, now.day, 20));
  final totals = await repo.lastNDayTotals(7);
  expect(totals.last.seconds, 150); expect(totals.last.count, 2);
  expect(await repo.todaySeconds(), 150);
});
test('bestSeconds picks max', () async { /* insert 60 then 90 → expect 90 */ });
test('streakDays over real rows', () async { /* insert yesterday and today (relative to now) → expect 2 */ });
```

- [ ] **Step 2: Run to verify FAIL** — Run: `flutter test test/session_repository_test.dart`

- [ ] **Step 3: Implement** the four methods. `lastNDayTotals` seeds a map from `lastNDates` with zeros, then adds rows from `allSessions()`; `groupedByDay` folds `allSessions()` preserving order.

- [ ] **Step 4: Run to verify PASS** — Run: `flutter test test/session_repository_test.dart`

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: best, today, streak, and daily-total queries"
```

### Task 4: Splash screen + app shell navigation

**Files:**
- Create: `lib/ui/splash_screen.dart`, `lib/ui/shell_screen.dart`, `lib/ui/train_screen.dart` (placeholder body for now), `lib/ui/history_screen.dart` (placeholder), `lib/ui/settings_screen.dart` (placeholder), `lib/main.dart` (rewrite), `test/shell_test.dart`
- Modify: `lib/ui/theme.dart` (unchanged), `pubspec.yaml` (nothing new)

**Interfaces:**
- Consumes: `SessionRepository` (Task 1), `SettingsController` (Task 8 — until then, construct placeholders without it; Task 8 rewires `main.dart` once).
- Produces:
  - `class SplashScreen extends StatefulWidget { const SplashScreen({super.key, required this.repo, required this.onReady}); final SessionRepository repo; final Widget onReady; }` — shows 馬步 + "Mabu Workout" on the seed-red background for 2 s while awaiting `repo.database`, then `Navigator.pushReplacement`
  - `class ShellScreen extends StatefulWidget { const ShellScreen({super.key, required this.repo}); final SessionRepository repo; }` — `NavigationBar` with Train / History / Settings destinations over an `IndexedStack`; keeps tab state
  - `main()`: opens `AppDatabase` + `SharedPreferences.getInstance()`, builds `SplashScreen(onReady: ShellScreen(repo: ...))`

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('splash navigates to shell after preload', (tester) async {
  final repo = SessionRepository(AppDatabase());
  await tester.pumpWidget(MaterialApp(home: SplashScreen(repo: repo, onReady: ShellScreen(repo: repo))));
  expect(find.text('Mabu Workout'), findsOneWidget);
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  expect(find.byType(NavigationBar), findsOneWidget);
  expect(find.text('Train'), findsOneWidget);
});
testWidgets('bottom tab switches page', (tester) async {
  /* build ShellScreen directly; tap History icon; expect placeholder text 'History' visible */
});
```

- [ ] **Step 2: Run to verify FAIL** — Run: `flutter test test/shell_test.dart`

- [ ] **Step 3: Implement** splash + shell + three placeholder screens (`Center(child: Text('<Name>'))` bodies; Train placeholder says `Train`). Splash: `Future.wait([Future.delayed(2s), repo.database])` then navigate.

- [ ] **Step 4: Run to verify PASS** — Run: `flutter test test/shell_test.dart`

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: splash screen and bottom navigation shell"
```

### Task 5: Free-hold timer screen

**Files:**
- Create: `lib/services/wakelock_service.dart`, `lib/ui/timer_screen.dart`
- Test: `test/timer_screen_test.dart`

**Interfaces:**
- Consumes: `SessionRepository.insert` (Task 1); `formatDuration` (Task 2).
- Produces:
  - `abstract class WakelockService { Future<void> enable(); Future<void> disable(); }` + `class WakelockServiceImpl implements WakelockService` (wraps `WakelockPlus.enable()/disable()`)
  - `class TimerScreen extends StatefulWidget { const TimerScreen({super.key, required this.repo, this.wakelock, this.clock}); final SessionRepository repo; final WakelockService? wakelock; final DateTime Function()? clock; }` — null wakelock → `WakelockServiceImpl`; null clock → `DateTime.now` (widget tests inject a mutable fake clock — `DateTime.now()` is NOT faked by flutter_test)
  - Flow: 5 s get-ready countdown ("Get into your 馬步" + 5…1, cancel button → pop, nothing saved, wakelock released) → count-up `mm:ss` where elapsed = `clock().difference(_start)` recomputed on each 200 ms `Timer.periodic` tick (never accumulated from ticks); ring = `CircularProgressIndicator` with `value: elapsedSeconds / bestSeconds` (capped at 1.0; 0 best → indeterminate); **Done** button → dialog "Hold m:ss — Save?" [Save/Discard] → Save calls `repo.insert(seconds: elapsed.inSeconds, startedAt: _start)` (always ≥ 1 s because the clock was advanced past the countdown) then `Navigator.pop` — **Give up** button pops without saving; `dispose()` always calls `wakelock.disable()`; every wakelock call is fire-and-forget with errors swallowed (a failed wakelock must never interrupt a hold — also keeps tests that push the real screen plugin-free)

- [ ] **Step 1: Write the failing tests** (inject a fake `WakelockService` recording calls)

```dart
// FakeClock: DateTime Function() backed by a mutable DateTime the test advances.
testWidgets('save after countdown writes session', (tester) async {
  /* clock = FakeClock(DateTime(2026, 11, 16, 7, 30));
     pump TimerScreen(repo, fakeWakelock, clock: () => clock.now);
     expect 'Get into your' visible; pump 5×1s → expect '0:00' visible;
     clock.advance(Duration(minutes: 1, seconds: 1)); pump();
     tap 'Done' → dialog shows '1:01'; tap 'Save';
     expect((await repo.allSessions()).single.seconds, 61);
     expect(fake.enabledCalls, 1); expect(fake.disabledCalls ≥ 1); */
});
testWidgets('cancel during countdown saves nothing', (tester) async {
  /* pump; while countdown visible tap 'Cancel' → expect repo empty, fake.disabledCalls ≥ 1 */
});
testWidgets('give up discards', (tester) async {
  /* countdown → settle; tap 'Give up'; confirm; repo empty */
});
```

- [ ] **Step 2: Run to verify FAIL** — Run: `flutter test test/timer_screen_test.dart`

- [ ] **Step 3: Implement** per Interfaces. In widget tests, pump past the countdown with `await tester.pump(const Duration(seconds: 5))`.

- [ ] **Step 4: Run to verify PASS** — Run: `flutter test test/timer_screen_test.dart`

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: free-hold timer with get-ready countdown and save flow"
```

### Task 6: Train tab — stats cards + start

**Files:**
- Modify: `lib/ui/train_screen.dart` (replace placeholder)
- Test: `test/train_screen_test.dart`

**Interfaces:**
- Consumes: `SessionRepository` aggregates (Task 3), `formatDuration` (Task 2), `TimerScreen` (Task 5).
- Produces: `class TrainScreen extends StatefulWidget { const TrainScreen({super.key, required this.repo}); final SessionRepository repo; }` — three stat cards (Best `formatDuration(bestSeconds)`, Streak `'d'` suffix, Today `formatDuration(todaySeconds)`), big **START HOLD** `FilledButton` → `await Navigator.push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => TimerScreen(repo: repo)))` → on return, reload stats; empty DB must render the same cards with zeros (Review Focus 1).

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('shows zeros on fresh install', (tester) async {
  /* pump TrainScreen with empty in-memory repo; expect '0:00', '0 d', 'START HOLD' */
});
testWidgets('shows stats and refreshes after route pop', (tester) async {
  /* seed repo: today 60 s and 90 s (relative to now); pump; expect best '1:30' and streak '1 d';
     tap START HOLD → pumpAndSettle (timer route is up) →
     pop it: tester.state<NavigatorState>(find.byType(Navigator)).pop(); pumpAndSettle;
     expect today card reads '2:30' (reloaded from repo — save flow itself is Task 5's test) */
});
```

- [ ] **Step 2: Run to verify FAIL** — Run: `flutter test test/train_screen_test.dart`

- [ ] **Step 3: Implement** per Interfaces. Reload in a `late` `Future<void> _stats` kicked off in `initState` and re-kicked after `Navigator.push` returns.

- [ ] **Step 4: Run to verify PASS** — Run: `flutter test test/train_screen_test.dart`

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: train tab with best, streak, today and start button"
```

### Task 7: History screen — 7-day bars + grouped list

**Files:**
- Modify: `lib/ui/history_screen.dart` (replace placeholder)
- Test: `test/history_screen_test.dart`

**Interfaces:**
- Consumes: `lastNDayTotals`, `groupedByDay`, `delete` (Tasks 1/3), `formatDuration` (Task 2).
- Produces: `class HistoryScreen extends StatefulWidget { const HistoryScreen({super.key, required this.repo}); final SessionRepository repo; }` — top: row of 7 `Container` bars (height ∝ `seconds / max(1, maxOfDay)`, capped, zero-days get a 2 dp stub) with weekday initials; below: per-day groups (header `'yyyy-MM-dd · total'`, rows `formatDuration(seconds)`); empty DB → `Text('No holds yet. Hold your first mabu!')`; long-press a row → confirm dialog → `repo.delete(id)` → reload (Review Focus 1).

- [ ] **Step 1: Write the failing test**

```dart
testWidgets('empty state message', (tester) async { /* pump with empty repo; expect the empty text */ });
testWidgets('renders seeded days and bars', (tester) async {
  /* seed today 60 s ×2; expect header '2026-11-16 · 2:00' (compute from DateTime.now()), two '1:00' rows, 7 bar widgets */
});
testWidgets('long-press deletes with confirm', (tester) async {
  /* seed 1 row; long-press it; tap 'Delete'; expect list empty afterward */
});
```

- [ ] **Step 2: Run to verify FAIL** — Run: `flutter test test/history_screen_test.dart`

- [ ] **Step 3: Implement** per Interfaces. Use `ListView.builder` (history can grow long — known test pitfall: `find` only sees built children; keep test data small).

- [ ] **Step 4: Run to verify PASS** — Run: `flutter test test/history_screen_test.dart`

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: history screen with weekly bars, day groups, delete"
```

### Task 8: Daily reminder — service, controller, settings UI

**Files:**
- Create: `lib/services/reminder_service.dart`, `lib/services/settings_controller.dart`
- Modify: `lib/ui/settings_screen.dart` (replace placeholder), `lib/ui/shell_screen.dart` (accept and forward the controller), `lib/main.dart` (wire `SettingsController` through splash → shell), `android/app/src/main/AndroidManifest.xml`
- Test: `test/settings_controller_test.dart`, `test/settings_screen_test.dart`

**Interfaces:**
- Consumes: `SharedPreferences` (Task 0 deps), placeholder `SettingsScreen`/`ShellScreen` (Task 4).
- Produces:
  - `ShellScreen` constructor becomes `ShellScreen({super.key, required this.repo, required this.controller})` and forwards `controller` to `SettingsScreen`
  - `abstract class ReminderService { Future<bool> requestPermission(); Future<void> scheduleDaily(int hour, int minute); Future<void> cancel(); }` + `ReminderServiceImpl` — `scheduleDaily` lazily runs `tz.initializeTimeZones()`, `zonedSchedule(reminderNotificationId, 'Mabu Workout', body 'Time to train your 馬步 today.', tz.TZDateTime.now(tz.local).add(...) aligned daily, …, matchDateTimeComponents: DateTimeComponents.time, androidScheduleMode: inexact)`; impl requests permission via the plugin's `requestNotificationsPermission()`
  - `class SettingsController extends ChangeNotifier { SettingsController({required ReminderService reminder, required SharedPreferences prefs}); bool reminderEnabled; int reminderHour; int reminderMinute; Future<bool> setEnabled(bool value); Future<void> setTime(int hour, int minute); }` — constructor loads persisted keys (defaults: false, 18, 0); `setEnabled(true)` → `requestPermission()`; if denied → stays/makes false, returns false (Review Focus 5); if granted → `scheduleDaily` + persist; `setEnabled(false)` → `cancel()` + persist; `setTime` persists and reschedules only when enabled
  - Settings screen: `SwitchListTile` (label 'Daily reminder'), time tile visible only when enabled showing `'18:00'` style, opens `showTimePicker` → `controller.setTime`

- [ ] **Step 1: Write the failing tests** (fake `ReminderService` recording calls)

```dart
test('enable with permission schedules and persists', () async {
  /* fake grants; prefs empty; await c.setEnabled(true); expect c.reminderEnabled, fake.scheduled single call (18,0), prefs key true */
});
test('enable denied reverts and does not schedule', () async {
  /* fake denies; expect setEnabled returns false, reminderEnabled false, scheduled empty */
});
test('disable cancels', () async { /* enable then disable → fake.cancelCalls 1, prefs false */ });
test('setTime reschedules only when enabled', () async { /* when enabled → schedule called with new time; when disabled → not called */ });
testWidgets('settings screen toggles and shows time', (tester) async {
  /* pump SettingsScreen(controller) with ListenableBuilder inside screen; tap switch → expect '18:00' visible */
});
```

- [ ] **Step 2: Run to verify FAIL** — Run: `flutter test test/settings_controller_test.dart test/settings_screen_test.dart`

- [ ] **Step 3: Implement** service + controller + screen. Manifest additions inside `<manifest>`/`<application>`: `android.permission.POST_NOTIFICATIONS`, `android.permission.RECEIVE_BOOT_COMPLETED`, `android.permission.VIBRATE`, and receiver `flutter_local_notifications` boot receiver per plugin docs. Enable desugaring in `android/app/build.gradle.kts`: `compileOptions { isCoreLibraryDesugaringEnabled = true }`, `dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }` (add to both defaultConfig kotlinOptions jvmTarget matches). `main.dart`: `final prefs = await SharedPreferences.getInstance(); final controller = SettingsController(reminder: ReminderServiceImpl(), prefs: prefs);` pass to shell → settings screen.

- [ ] **Step 4: Run to verify PASS** — Run: `flutter test` (whole suite — Task 4 shell test must still pass after main.dart rewiring)

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "feat: daily reminder with permission handling and settings screen"
```

### Task 9: Native splash, icon, release APK

**Files:**
- Modify: `pubspec.yaml` (`flutter_native_splash` config block), `android/` (icon resources), `README.md` (create — build/run instructions)

**Interfaces:**
- Consumes: everything above. Produces: release artifact `build/app/outputs/flutter-apk/app-release.apk`.

- [ ] **Step 1: Configure native splash** — pubspec block: color `#C62828`, no image (glyph drawn in-app) or a generated 1024 px `assets/icon/mabu.png` (red tile, white 馬步 — optional stretch; acceptable fallback: color-only). Run: `dart run flutter_native_splash:create`. Expected: "✅ Successfully generated".

- [ ] **Step 2: App icon (stretch)** — if a 1024 px PNG exists, add `flutter_launcher_icons` config + run `dart run flutter_launcher_icons`; otherwise skip (adaptive icon stays default).

- [ ] **Step 3: Full verification**

Run: `flutter analyze` — Expected: `No issues found!`
Run: `flutter test` — Expected: all suites PASS.
Run: `flutter build apk --release` — Expected: `Built build/app/outputs/flutter-apk/app-release.apk`.

- [ ] **Step 4: On-device smoke check (if a device is attached)** — `flutter install`, then verify: splash → train zeros → 5 s countdown → save a short hold → history row → reminder toggle asks permission. Note anything broken as follow-up tasks.

- [ ] **Step 5: Commit**

```bash
git add -A && git commit -m "chore: native splash, icon, readme, release build"
```
