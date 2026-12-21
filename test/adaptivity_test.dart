import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/services/training_mode_controller.dart';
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

  Future<void> pumpTrain(
    WidgetTester tester, {
    TrainingModeController? trainingMode,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(
          body: TrainScreen(
            repo: repo,
            clock: () => clock.now,
            wakelock: wakelock,
            trainingMode: trainingMode,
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

  testWidgets(
    'train keeps the mode selector and CTA above the fold at 360x640',
    (tester) async {
      useWindow(tester, const Size(360, 640));
      await pumpTrain(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Free hold'), findsOneWidget);
      expect(find.text('Level guidance'), findsOneWidget);
      expect(
        tester.getRect(find.text('START HOLD')).bottom,
        lessThanOrEqualTo(640),
      );
      // The ledger leads; the mode row and action sit together below it.
      final ledgerBottom = tester
          .getRect(find.byKey(const Key('stat-Best')))
          .bottom;
      final modeTop = tester
          .getRect(find.bySemanticsLabel('Training mode'))
          .top;
      final ctaTop = tester.getRect(find.text('START HOLD')).top;
      expect(modeTop, greaterThanOrEqualTo(ledgerBottom));
      expect(ctaTop, greaterThanOrEqualTo(modeTop));
    },
  );

  testWidgets('mode labels stay inside their segments at 2.0', (tester) async {
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpTrain(tester);

    expect(tester.takeException(), isNull);
    for (final label in ['Free hold', 'Level guidance']) {
      final text = tester.getRect(find.text(label));
      final segment = tester.getRect(find.bySemanticsLabel(label));
      expect(text.top, greaterThanOrEqualTo(segment.top - 0.5));
      expect(text.bottom, lessThanOrEqualTo(segment.bottom + 0.5));
      expect(text.left, greaterThanOrEqualTo(segment.left - 0.5));
      expect(text.right, lessThanOrEqualTo(segment.right + 0.5));
    }
    expect(
      tester.getSize(find.bySemanticsLabel('Level guidance')).height,
      greaterThan(52),
    );
  });

  testWidgets('guided Train survives 2.0 text on a 360x640 phone', (
    tester,
  ) async {
    final mode = TrainingModeController();
    await mode.setGuidedLevel(2);
    useWindow(tester, const Size(360, 640), textScale: 2);
    await pumpTrain(tester, trainingMode: mode);

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('guided-level-summary')), findsOneWidget);
    // Large text pins the primary action below the scrolling practice.
    expect(
      tester.getRect(find.text('START HOLD')).bottom,
      lessThanOrEqualTo(640),
    );
    expect(find.text('Change level'), findsOneWidget);
  });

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

  testWidgets('train stats keep full text scaling at 2.0', (tester) async {
    useWindow(tester, const Size(360, 640));
    await pumpTrain(tester);
    final baseHeight = tester
        .getRect(
          find
              .descendant(
                of: find.byKey(const Key('stat-Best')),
                matching: find.byType(Text),
              )
              .first,
        )
        .height;

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await pumpTrain(tester);

    expect(tester.takeException(), isNull);
    final best = find.byKey(const Key('stat-Best'));
    final streak = find.byKey(const Key('stat-Streak'));
    final scaledHeight = tester
        .getRect(find.descendant(of: best, matching: find.byType(Text)).first)
        .height;

    // Shrinking inside a fixed column does not count as supporting large text.
    expect(scaledHeight, greaterThan(baseHeight * 1.7));
    expect(
      find.descendant(of: best, matching: find.byType(FittedBox)),
      findsNothing,
    );
    // The ledger reflows into rows instead of squeezing three columns.
    expect(
      tester.getRect(streak).top,
      greaterThanOrEqualTo(tester.getRect(best).bottom),
    );
  });

  testWidgets('history totals keep full text scaling at 2.0', (tester) async {
    final today = clock.now;
    await repo.insert(
      seconds: 95,
      startedAt: DateTime(today.year, today.month, today.day - 1, 9),
    );
    await repo.insert(
      seconds: 49,
      startedAt: DateTime(today.year, today.month, today.day, 9),
    );
    useWindow(tester, const Size(360, 640));

    Finder totalText(String text) => find.descendant(
      of: find.byKey(const Key('day-bars')),
      matching: find.text(text),
    );
    await pumpHistory(tester);
    final baseHeight = tester.getRect(totalText('49s')).height;

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await pumpHistory(tester);

    expect(tester.takeException(), isNull);
    final scaled = totalText('49s');
    expect(tester.getRect(scaled).height, greaterThan(baseHeight * 1.7));
    expect(
      find.ancestor(of: scaled, matching: find.byType(FittedBox)),
      findsNothing,
    );

    final yesterday = tester.getRect(totalText('1m 35s'));
    final todayTotal = tester.getRect(scaled);
    final chart = tester.getRect(find.byKey(const Key('day-bars')));
    expect(yesterday.overlaps(todayTotal), isFalse);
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
    // The mark yields and the practice scrolls on a short window; the stat
    // block remains reachable above the pinned action.
    await tester.ensureVisible(find.byKey(const Key('stat-Best')));
    await tester.pumpAndSettle();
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

  testWidgets('history empty state scrolls into view at 2.0 in landscape', (
    tester,
  ) async {
    useWindow(tester, const Size(640, 360), textScale: 2);
    await pumpHistory(tester);

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('No holds yet.'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No holds yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    expect(find.text('0s'), findsOneWidget);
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

  testWidgets('timer readouts grow with the system text size', (tester) async {
    Future<double> measure(double scale, {required bool running}) async {
      useWindow(tester, const Size(360, 640), textScale: scale);
      await pumpTimer(tester);
      if (running) await advance(tester, const Duration(seconds: 5));
      return tester.getRect(find.byKey(const Key('main-readout'))).height;
    }

    final baseCountdown = await measure(1, running: false);
    final largeCountdown = await measure(2, running: false);
    expect(largeCountdown, greaterThan(baseCountdown * 1.7));

    final baseHold = await measure(1, running: true);
    final largeHold = await measure(2, running: true);
    expect(largeHold, greaterThan(baseHold * 1.5));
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
    expect(find.text('0s'), findsOneWidget);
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
