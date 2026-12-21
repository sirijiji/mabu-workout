import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:mabu_workout/ui/timer_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

/// The main readout widget: the hold duration (with the ring) once the hold
/// runs, the countdown otherwise — a single key for both phases.
Finder mainReadout({String? text}) => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      w.key == const Key('main-readout') &&
      (text == null || w.data == text),
);

/// Drives the ring: the progress ring while holding, the countdown ring while
/// getting ready.
CircularProgressIndicator ring(WidgetTester tester) => tester
    .widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator));

/// Celadon, the earned-record glaze.
const _green = MabuTheme.celadon;

/// The ring colour settles on the target once the transition completes.
Matcher ringColour(Color colour) =>
    isA<Color>().having((c) => c.toARGB32(), 'argb', colour.toARGB32());

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  late SessionRepository repo;
  late FakeWakelock wakelock;
  late FakeClock clock;

  setUp(() {
    repo = SessionRepository(AppDatabase());
    wakelock = FakeWakelock();
    clock = FakeClock();
  });

  Future<void> pumpTimer(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TimerScreen(
          repo: repo,
          wakelock: wakelock,
          clock: () => clock.now,
        ),
      ),
    );
  }

  /// Move the injected clock forward [d] and pump [d] of fake-async time,
  /// landing exactly on the new instant.
  Future<void> advance(WidgetTester tester, Duration d) async {
    clock.advance(d);
    await tester.pump(d);
  }

  /// Jump to the moment a phase transition starts, then let the short
  /// decorative animations (ring colour, progress) settle.
  Future<void> advanceSettled(WidgetTester tester, Duration d) async {
    await advance(tester, d);
    await tester.pump(Duration.zero);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> startHold(WidgetTester tester) async {
    await pumpTimer(tester);
    await advance(tester, const Duration(seconds: 5));
  }

  testWidgets('save after countdown writes session', (tester) async {
    await pumpTimer(tester);
    expect(find.textContaining('Get into your'), findsOneWidget);

    await advance(tester, const Duration(seconds: 5));
    expect(mainReadout(text: '0:00'), findsOneWidget);

    await advance(tester, const Duration(minutes: 1, seconds: 1));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1:01'), findsWidgets);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = await repo.allSessions();
    expect(saved.single.seconds, 61);
    expect(wakelock.enabledCalls, 1);
    expect(wakelock.disabledCalls, greaterThanOrEqualTo(1));
  });

  testWidgets('cancel during countdown saves nothing', (tester) async {
    await pumpTimer(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(await repo.allSessions(), isEmpty);
    expect(wakelock.enabledCalls, 1);
    expect(wakelock.disabledCalls, greaterThanOrEqualTo(1));
  });

  testWidgets('give up discards', (tester) async {
    await pumpTimer(tester);
    await advance(tester, const Duration(seconds: 5));
    await tester.tap(find.text('Give up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(await repo.allSessions(), isEmpty);
  });

  testWidgets('done freezes the hold — later time is not saved', (
    tester,
  ) async {
    await pumpTimer(tester);
    await advance(tester, const Duration(seconds: 5));
    await advance(tester, const Duration(minutes: 1, seconds: 1));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Time keeps passing while the user reads the dialog.
    await advance(tester, const Duration(seconds: 10));

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect((await repo.allSessions()).single.seconds, 61);
  });

  testWidgets('system back while running asks before discarding', (
    tester,
  ) async {
    await pumpTimer(tester);
    await advance(tester, const Duration(seconds: 5));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Discard this hold?'), findsOneWidget);
    expect(await repo.allSessions(), isEmpty);
  });

  testWidgets('back during the countdown leaves without asking', (
    tester,
  ) async {
    await pumpTimer(tester);
    expect(find.textContaining('Get into your'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Discard this hold?'), findsNothing);
    expect(await repo.allSessions(), isEmpty);
  });

  testWidgets('countdown ticks 5, 4, 3, 2 then starts the hold', (
    tester,
  ) async {
    await pumpTimer(tester);
    expect(find.text('5'), findsOneWidget);

    for (final shown in ['4', '3', '2', '1']) {
      await advance(tester, const Duration(seconds: 1));
      expect(find.text(shown), findsOneWidget);
    }
    // The instant the countdown ends (five seconds after the start) the hold
    // is on screen with the clock already running.
    clock.advance(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('1'), findsNothing);
    expect(mainReadout(text: '0:00'), findsOneWidget);

    // Elapsed comes from the clock, not from the number of ticks.
    await advance(tester, const Duration(seconds: 30));
    expect(mainReadout(text: '0:30'), findsOneWidget);
  });

  testWidgets('the countdown sits on the window centre line', (tester) async {
    await pumpTimer(tester);

    // The whole countdown block was left-aligned because its column
    // shrink-wrapped to the widest child under the scroll view.
    final screenCentre = tester.getCenter(find.byType(Scaffold)).dx;
    expect(
      tester.getCenter(find.text('Get into your 馬步')).dx,
      closeTo(screenCentre, 1),
    );
    expect(
      tester.getCenter(find.byType(CircularProgressIndicator)).dx,
      closeTo(screenCentre, 1),
    );
    expect(tester.getCenter(mainReadout()).dx, closeTo(screenCentre, 1));
    expect(tester.getCenter(find.text('Cancel')).dx, closeTo(screenCentre, 1));
  });

  testWidgets('record state: ring turns green and NEW RECORD fades in', (
    tester,
  ) async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 30,
      startedAt: DateTime(now.year, now.month, now.day, 7),
    );
    await startHold(tester);

    expect(mainReadout(text: '0:00'), findsOneWidget);
    expect(find.text('NEW RECORD'), findsOneWidget);

    await advance(tester, const Duration(seconds: 15));
    expect(mainReadout(text: '0:15'), findsOneWidget);
    expect(ring(tester).color, MabuTheme.cinnabar);

    await advanceSettled(tester, const Duration(seconds: 16));
    expect(mainReadout(text: '0:31'), findsOneWidget);
    expect(ring(tester).color, ringColour(_green));
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.text('NEW RECORD'),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity,
      1,
    );
  });

  testWidgets('first hold: the first second already sets a record', (
    tester,
  ) async {
    await startHold(tester);
    expect(ring(tester).color, MabuTheme.cinnabar);

    await advanceSettled(tester, const Duration(seconds: 1));
    expect(ring(tester).color, ringColour(_green));
    expect(find.text('NEW RECORD'), findsOneWidget);
  });

  testWidgets('a tie with the best is not a record', (tester) async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 20,
      startedAt: DateTime(now.year, now.month, now.day, 7),
    );
    await startHold(tester);
    await advanceSettled(tester, const Duration(seconds: 20));

    // 0:20 is not "more than 20": the ring stays ember, the label hidden.
    expect(mainReadout(text: '0:20'), findsOneWidget);
    expect(ring(tester).color, MabuTheme.cinnabar);
    final label = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('NEW RECORD'),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(label.opacity, 0);

    await advanceSettled(tester, const Duration(seconds: 1));
    expect(ring(tester).color, ringColour(_green));
  });

  testWidgets('tapping outside Save hold keeps the dialog and the hold', (
    tester,
  ) async {
    await startHold(tester);
    await advance(tester, const Duration(seconds: 10));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Save hold'), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('Save hold'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await repo.allSessions()).single.seconds, 10);
  });

  testWidgets('system back on Save hold returns to the frozen timer', (
    tester,
  ) async {
    await startHold(tester);
    await advance(tester, const Duration(seconds: 10));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Save hold'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Save hold'), findsNothing);
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(mainReadout(text: '0:10'), findsOneWidget);
    expect(await repo.allSessions(), isEmpty);

    // The hold stays frozen while the user decides; Done can reopen it.
    await advance(tester, const Duration(seconds: 5));
    expect(mainReadout(text: '0:10'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Save hold'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await repo.allSessions()).single.seconds, 10);
  });

  testWidgets('the save dialog has no em-dash', (tester) async {
    await startHold(tester);
    await advance(tester, const Duration(seconds: 1));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Hold 0:01. Save?'), findsOneWidget);
  });

  testWidgets('hold start and a new record cue the haptic channel', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await startHold(tester);
    expect(calls, contains('HapticFeedbackType.selectionClick'));

    await advance(tester, const Duration(seconds: 1));
    expect(calls, contains('HapticFeedbackType.mediumImpact'));

    // One cue per hold, not one per tick.
    await advance(tester, const Duration(seconds: 4));
    expect(
      calls.where((c) => c == 'HapticFeedbackType.mediumImpact').length,
      1,
    );
  });

  testWidgets('sub-second hold saves as one second', (tester) async {
    await startHold(tester);
    await advance(tester, const Duration(milliseconds: 400));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect((await repo.allSessions()).single.seconds, 1);
  });

  testWidgets('giving up keeps the hold running', (tester) async {
    await startHold(tester);
    await advance(tester, const Duration(seconds: 15));

    await tester.tap(find.text('Give up'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this hold?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(mainReadout(text: '0:15'), findsOneWidget);

    // Still running: time keeps accruing after the dialog closed.
    await advance(tester, const Duration(seconds: 1));
    expect(mainReadout(text: '0:16'), findsOneWidget);
    expect(await repo.allSessions(), isEmpty);
  });

  testWidgets('a failed save reports it and the same hold can be retried', (
    tester,
  ) async {
    await startHold(tester);
    await advance(tester, const Duration(seconds: 30));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // A broken schema stands in for any storage failure.
    final db = await repo.db.database;
    await db.execute('DROP TABLE sessions');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't save this hold. Try again."), findsOneWidget);
    // The timer is still on screen with the frozen hold, not popped.
    expect(mainReadout(text: '0:30'), findsOneWidget);

    // Repair the schema: Done reopens the dialog for the frozen 0:30 and
    // Save stores that value once.
    await db.execute('''
      CREATE TABLE sessions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL,
        startedAt INTEGER NOT NULL,
        seconds INTEGER NOT NULL
      )
    ''');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0:30'), findsWidgets);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect((await repo.allSessions()).single.seconds, 30);
  });

  testWidgets('Remove animations collapses the decorative tweens', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: TimerScreen(
          repo: repo,
          wakelock: wakelock,
          clock: () => clock.now,
        ),
      ),
    );
    await tester.pump();

    final countdownTween = tester.widget<TweenAnimationBuilder<double>>(
      find.byType(TweenAnimationBuilder<double>),
    );
    expect(countdownTween.duration, Duration.zero);

    clock.advance(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));

    final recordFade = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text('NEW RECORD'),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(recordFade.duration, Duration.zero);
  });

  testWidgets('the progress ring is labelled for screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await startHold(tester);

    expect(find.bySemanticsLabel('First hold progress'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'the stance cue is shown in the countdown and the shadow in the hold',
    (tester) async {
      await pumpTimer(tester);

      // The countdown teaches the stance with a smaller cue above the ring.
      final cue = find.byKey(const Key('stance-shadow'));
      expect(cue, findsOneWidget);
      final cueImage = tester.widget<Image>(cue);
      expect(
        (cueImage.image as AssetImage).assetName,
        'assets/images/mabu-stance.png',
      );
      expect(cueImage.excludeFromSemantics, isTrue);
      expect(tester.getSize(cue).width, lessThanOrEqualTo(80));

      await advance(tester, const Duration(seconds: 5));

      // Once the hold runs, the shadow takes its full 96 px size.
      final shadow = find.byKey(const Key('stance-shadow'));
      expect(shadow, findsOneWidget);
      expect(tester.getSize(shadow).width, closeTo(96, 0.5));
    },
  );

  testWidgets('wakelock failure never interrupts the hold', (tester) async {
    wakelock.failFirstEnable = true;
    await pumpTimer(tester);
    await advance(tester, const Duration(milliseconds: 500));
    // The first attempt failed; the screen retried so it still stays awake.
    expect(wakelock.enabledCalls, 2);

    await advance(tester, const Duration(seconds: 5));
    expect(mainReadout(text: '0:00'), findsOneWidget);
    expect(find.text('Give up'), findsOneWidget);

    await advance(tester, const Duration(seconds: 10));
    expect(mainReadout(text: '0:10'), findsOneWidget);
  });
}
