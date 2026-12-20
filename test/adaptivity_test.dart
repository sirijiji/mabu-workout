import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/ui/history_screen.dart';
import 'package:mabu_workout/ui/seal_mark.dart';
import 'package:mabu_workout/ui/settings_screen.dart';
import 'package:mabu_workout/ui/splash_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:mabu_workout/ui/timer_screen.dart';
import 'package:mabu_workout/ui/train_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

/// Layout probes for the window shapes Android can hand the app: landscape,
/// the maximum font scale, and a phone-sized portrait window.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  late SessionRepository repo;
  late FakeClock clock;
  late FakeWakelock wakelock;

  setUp(() {
    clock = FakeClock();
    wakelock = FakeWakelock();
    repo = SessionRepository(AppDatabase(), clock: () => clock.now);
  });

  void useWindow(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> pumpTrain(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(
          body: TrainScreen(
            repo: repo,
            clock: () => clock.now,
            wakelock: wakelock,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpHistory(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(
          body: HistoryScreen(repo: repo, clock: () => clock.now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpSettings(WidgetTester tester) async {
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(body: SettingsScreen(controller: built.controller)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpTimer(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: TimerScreen(
          repo: repo,
          clock: () => clock.now,
          wakelock: wakelock,
        ),
      ),
    );
    await tester.pump();
  }

  /// Moves the clock and fake time to [d] after the timer starts.
  Future<void> advance(WidgetTester tester, Duration d) async {
    clock.advance(d);
    await tester.pump(d);
  }

  /// Pumps the splash through its minimum brand beat (and, on success, the
  /// route push to the shell).
  Future<void> pumpSplash(
    WidgetTester tester, {
    Future<void> Function()? prepare,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: SplashScreen(
          repo: repo,
          onReady: const Scaffold(body: Text('shell')),
          prepare: prepare,
        ),
      ),
    );
    await tester.pump(SplashScreen.minimumDuration);
    await tester.pumpAndSettle();
  }

  testWidgets('train survives a 640x360 landscape window', (tester) async {
    useWindow(tester, const Size(640, 360));
    await pumpTrain(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('START HOLD'), findsOneWidget);

    // A 360 dp short window may need a small scroll; the action stays reachable.
    await tester.ensureVisible(find.text('START HOLD'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('START HOLD')).bottom,
      lessThanOrEqualTo(360),
    );
  });

  testWidgets('train survives a 2.0 text scale on a 360x640 phone', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpTrain(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('START HOLD'), findsOneWidget);

    // The content may scroll; the primary action must still be reachable.
    await tester.ensureVisible(find.text('START HOLD'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('START HOLD')).bottom,
      lessThanOrEqualTo(640),
    );
  });

  testWidgets('train shows the ledger above the fold in 800x360 landscape', (
    tester,
  ) async {
    useWindow(tester, const Size(800, 360));
    await pumpTrain(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(SealMark), findsNothing);
    final best = tester.getRect(find.byKey(const Key('stat-Best')));
    final cta = tester.getRect(find.text('START HOLD'));
    expect(best.top, greaterThanOrEqualTo(0));
    expect(best.bottom, lessThanOrEqualTo(cta.top));
  });

  testWidgets('train ledger rules span the scaled stat block at 2.0', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpTrain(tester);

    expect(tester.takeException(), isNull);
    final statHeight = tester
        .getSize(find.byKey(const Key('stat-Best')))
        .height;
    final rules = find.byKey(const Key('ledger-rule'));
    expect(rules, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      expect(
        tester.getSize(rules.at(i)).height,
        greaterThanOrEqualTo(statHeight - 0.5),
      );
    }
  });

  testWidgets('history totals stay separated at 2.0 text scale', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    final today = clock.now;
    await repo.insert(
      seconds: 95,
      startedAt: DateTime(today.year, today.month, today.day - 1, 9),
    );
    await repo.insert(
      seconds: 49,
      startedAt: DateTime(today.year, today.month, today.day, 9),
    );
    await pumpHistory(tester);

    expect(tester.takeException(), isNull);
    final yesterday = tester.getRect(find.byKey(const Key('day-total-5')));
    final todayTotal = tester.getRect(find.byKey(const Key('day-total-6')));
    final chart = tester.getRect(find.byKey(const Key('day-bars')));
    expect(yesterday.right + 2, lessThanOrEqualTo(todayTotal.left));
    expect(yesterday.left, greaterThanOrEqualTo(chart.left));
    expect(todayTotal.right, lessThanOrEqualTo(chart.right));
  });

  testWidgets('train keeps START HOLD visible at 2.0 in landscape', (
    tester,
  ) async {
    useWindow(tester, const Size(800, 360), textScale: 2);
    await pumpTrain(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('START HOLD'), findsOneWidget);
    // Pinned below the scrolling practice: no scroll needed to start a hold.
    final cta = tester.getRect(find.text('START HOLD'));
    expect(cta.bottom, lessThanOrEqualTo(360));
    // The mark yields so the whole stat row stays above the action.
    expect(
      tester.getRect(find.byKey(const Key('stat-Best'))).bottom,
      lessThanOrEqualTo(cta.top),
    );
  });

  testWidgets('history caps the week chart on an expanded window', (
    tester,
  ) async {
    useWindow(tester, const Size(1200, 800));
    await pumpHistory(tester);

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const Key('day-bars'))).width,
      lessThanOrEqualTo(MabuTheme.columnMaxWidth),
    );
  });

  testWidgets('history empty state survives a 2.0 text scale on a phone', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpHistory(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('No holds yet.'), findsOneWidget);
  });

  testWidgets('history empty state survives a short landscape window', (
    tester,
  ) async {
    useWindow(tester, const Size(640, 360));
    await pumpHistory(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('No holds yet.'), findsOneWidget);
  });

  testWidgets('history empty state survives landscape at 2.0 text', (
    tester,
  ) async {
    useWindow(tester, const Size(640, 360), textScale: 2);
    await pumpHistory(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('No holds yet.'), findsOneWidget);
  });

  testWidgets('settings keeps a readable width on an expanded window', (
    tester,
  ) async {
    useWindow(tester, const Size(1200, 800));
    await pumpSettings(tester);

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(ListView)).width,
      lessThanOrEqualTo(MabuTheme.columnMaxWidth),
    );
  });

  testWidgets('timer survives a 640x360 landscape window in both phases', (
    tester,
  ) async {
    useWindow(tester, const Size(640, 360));
    await pumpTimer(tester);

    expect(find.textContaining('Get into your'), findsOneWidget);
    // The countdown cue yields on a short window so the ring and Cancel fit.
    expect(find.byKey(const Key('stance-shadow')), findsNothing);
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Cancel')).bottom, lessThanOrEqualTo(360));
    expect(tester.takeException(), isNull);

    await advance(tester, const Duration(seconds: 5));
    expect(find.text('0:00'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Give up'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Short but wide: the shadow moves beside the ring instead of vanishing.
    final shadow = tester.getRect(find.byKey(const Key('stance-shadow')));
    final ring = tester.getRect(find.byType(CircularProgressIndicator));
    expect(shadow.right, lessThanOrEqualTo(ring.left));
    expect(shadow.left, greaterThanOrEqualTo(0));
    expect(ring.right, lessThanOrEqualTo(640));
    expect(ring.height, greaterThanOrEqualTo(160));
    // The actions stay on screen while the ring takes what is left.
    expect(tester.getRect(find.text('Done')).bottom, lessThanOrEqualTo(360));
  });

  testWidgets('timer shadow yields only when no paired layout fits', (
    tester,
  ) async {
    useWindow(tester, const Size(260, 360));
    await pumpTimer(tester);
    await advance(tester, const Duration(seconds: 5));

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('stance-shadow')), findsNothing);
    expect(find.text('Done'), findsOneWidget);
    expect(tester.getRect(find.text('Done')).bottom, lessThanOrEqualTo(360));
  });

  testWidgets('timer survives a 2.0 text scale on a 360x640 phone', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpTimer(tester);

    await advance(tester, const Duration(seconds: 5));
    expect(find.text('0:00'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(tester.getRect(find.text('Done')).bottom, lessThanOrEqualTo(640));
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash survives a 2.0 text scale on a 360x640 phone', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpSplash(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('shell'), findsOneWidget);
  });

  testWidgets('splash failure at 2.0 keeps the retry action reachable', (
    tester,
  ) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpSplash(
      tester,
      prepare: () async => throw Exception('database unavailable'),
    );

    expect(tester.takeException(), isNull);
    expect(find.text("Couldn't open your records."), findsOneWidget);

    await tester.ensureVisible(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Retry')).bottom, lessThanOrEqualTo(640));
  });
}
