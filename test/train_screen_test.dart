import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/content/stance_guide.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/services/audio_cue_service.dart';
import 'package:mabu_workout/services/settings_controller.dart';
import 'package:mabu_workout/services/training_mode_controller.dart';
import 'package:mabu_workout/ui/guided_session_screen.dart';
import 'package:mabu_workout/ui/seal_mark.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:mabu_workout/ui/timer_screen.dart';
import 'package:mabu_workout/ui/train_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

/// Stat tile values by key, independent of layout order or surrounding text.
String statValue(WidgetTester tester, String label) => tester
    .widget<Text>(
      find
          .descendant(
            of: find.byKey(Key('stat-$label')),
            matching: find.byType(Text),
          )
          .first,
    )
    .data!;

/// Keeps the initial stats load pending until the test completes it.
class _PendingRepository extends SessionRepository {
  _PendingRepository() : super(AppDatabase());

  final Completer<int> best = Completer<int>();

  @override
  Future<int> bestSeconds() => best.future;

  @override
  Future<int> todaySeconds() async => 0;

  @override
  Future<int> streakDays() async => 0;
}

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
    // Test pushes "today" around with the clock — pin the real one for inserts.
  });

  Future<void> pumpTrain(
    WidgetTester tester, {
    TrainingModeController? trainingMode,
    SettingsController? settings,
    AudioCuePlayer? audioCues,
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
            settings: settings,
            audioCues: audioCues,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows zeros on fresh install', (tester) async {
    await pumpTrain(tester);
    expect(statValue(tester, 'Best'), '0s');
    expect(statValue(tester, 'Streak'), '0 days');
    expect(statValue(tester, 'Today'), '0s');
    expect(find.text('START HOLD'), findsOneWidget);
  });

  testWidgets('each stat is one spoken label', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpTrain(tester);

    expect(find.bySemanticsLabel('Best, 0 seconds'), findsOneWidget);
    expect(find.bySemanticsLabel('Streak, 0 days'), findsOneWidget);
    expect(find.bySemanticsLabel('Today, 0 seconds'), findsOneWidget);
    expect(find.bySemanticsLabel('BEST'), findsNothing);

    semantics.dispose();
  });

  testWidgets('shows a loading ledger instead of false zeros', (tester) async {
    final pending = _PendingRepository();
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(body: TrainScreen(repo: pending)),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('stats-loading')), findsOneWidget);
    expect(find.text('0 days'), findsNothing);

    pending.best.complete(65);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('stats-loading')), findsNothing);
    expect(statValue(tester, 'Best'), '1m 5s');
  });

  testWidgets('starts in free hold with no level summary', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpTrain(tester);

    expect(find.text('Free hold'), findsOneWidget);
    expect(find.text('Level guidance'), findsOneWidget);
    expect(find.byKey(const Key('guided-level-summary')), findsNothing);
    final free = tester
        .getSemantics(find.bySemanticsLabel('Free hold'))
        .getSemanticsData();
    expect(free.flagsCollection.isSelected.toBoolOrNull(), isTrue);
    expect(free.hasAction(SemanticsAction.tap), isTrue);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Level guidance'))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    semantics.dispose();
  });

  testWidgets('choosing a level shows guidance and can switch back to free', (
    tester,
  ) async {
    final mode = TrainingModeController();
    await pumpTrain(tester, trainingMode: mode);

    await tester.tap(find.text('Level guidance'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a level'), findsOneWidget);
    for (final level in stanceLevels) {
      expect(find.byKey(Key('level-choice-${level.number}')), findsOneWidget);
    }
    expect(
      tester
          .getSemantics(find.byKey(const Key('level-choice-1')))
          .getSemanticsData()
          .hasAction(SemanticsAction.tap),
      isTrue,
    );
    final suggested = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('level-choice-1')),
        matching: find.text('Suggested by your best'),
      ),
    );
    expect(suggested.style?.color, isNot(MabuTheme.celadon));

    await tester.tap(find.byKey(const Key('level-choice-2')));
    await tester.pumpAndSettle();

    expect(mode.mode, TrainingMode.guided);
    expect(mode.guidedLevel, 2);
    expect(find.byKey(const Key('guided-level-summary')), findsOneWidget);
    expect(find.text('Level 2 · First minute'), findsOneWidget);
    expect(find.text(stanceLevels[1].target), findsOneWidget);
    expect(find.text('Change level'), findsOneWidget);

    await tester.tap(find.text('Free hold'));
    await tester.pumpAndSettle();
    expect(mode.mode, TrainingMode.free);
    expect(find.byKey(const Key('guided-level-summary')), findsNothing);
  });

  testWidgets('guided START HOLD passes the selected level to the timer', (
    tester,
  ) async {
    final mode = TrainingModeController();
    await mode.setGuidedLevel(2);
    await pumpTrain(tester, trainingMode: mode);

    expect(find.text('Level 2 · First minute'), findsOneWidget);
    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle();

    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.byKey(const Key('guided-target')), findsOneWidget);
    expect(find.text('Level 2 · target 1m'), findsOneWidget);
  });

  testWidgets('level 1 guidance opens the three-set session', (tester) async {
    final mode = TrainingModeController();
    await mode.setGuidedLevel(1);
    await pumpTrain(tester, trainingMode: mode);

    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle();

    expect(
      find.byType(GuidedSessionScreen, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('Set 1 of 3'), findsOneWidget);
    expect(find.text('Level 1 · target 30s'), findsOneWidget);
  });

  testWidgets('ending a guided session shows a set summary and updates stats', (
    tester,
  ) async {
    final mode = TrainingModeController();
    await mode.setGuidedLevel(1);
    await pumpTrain(tester, trainingMode: mode);

    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle();
    clock.advance(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    clock.advance(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Rest'), findsOneWidget);
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();
    expect(find.text('Session ended'), findsOneWidget);
    await tester.tap(find.byKey(const Key('summary-done')));
    await tester.pumpAndSettle();

    expect(find.byType(GuidedSessionScreen), findsNothing);
    expect(find.text('Saved 1 set · 10s total'), findsOneWidget);
    expect(statValue(tester, 'Best'), '10s');
    expect(statValue(tester, 'Today'), '10s');
    expect(statValue(tester, 'Streak'), '1 day');
  });

  testWidgets('the hero seal carries the stance silhouette, not hanzi', (
    tester,
  ) async {
    await pumpTrain(tester);

    final seal = find.byType(SealMark);
    expect(seal, findsOneWidget);
    expect(find.descendant(of: seal, matching: find.text('馬步')), findsNothing);
    final image = tester.widget<Image>(
      find.descendant(of: seal, matching: find.byType(Image)),
    );
    expect(
      (image.image as AssetImage).assetName,
      'assets/images/mabu-stance.png',
    );
  });

  testWidgets('shows the best, the streak and today\'s total', (tester) async {
    final d = clock.now;
    await repo.insert(
      seconds: 90,
      startedAt: DateTime(d.year, d.month, d.day, 8),
    );
    await repo.insert(
      seconds: 60,
      startedAt: DateTime(d.year, d.month, d.day, 20),
    );
    await repo.insert(
      seconds: 120,
      startedAt: DateTime(d.year, d.month, d.day - 1, 20),
    );

    await pumpTrain(tester);
    expect(statValue(tester, 'Best'), '2m');
    expect(statValue(tester, 'Streak'), '2 days');
    expect(statValue(tester, 'Today'), '2m 30s');
  });

  testWidgets('yesterday only: streak counts it but today stays 0s', (
    tester,
  ) async {
    final d = clock.now;
    await repo.insert(
      seconds: 120,
      startedAt: DateTime(d.year, d.month, d.day - 1, 20),
    );

    await pumpTrain(tester);
    expect(statValue(tester, 'Streak'), '1 day');
    expect(statValue(tester, 'Today'), '0s');
  });

  testWidgets('a saved hold updates the stats and shows a snackbar', (
    tester,
  ) async {
    await pumpTrain(tester);

    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle();
    expect(find.byType(TimerScreen), findsOneWidget);

    clock.advance(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    clock.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.byType(TimerScreen), findsNothing);
    expect(find.text('Saved 30s hold'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
    expect(statValue(tester, 'Best'), '30s');
    expect(statValue(tester, 'Today'), '30s');
    expect(statValue(tester, 'Streak'), '1 day');
  });

  testWidgets('the Settings audio choice reaches a new hold', (tester) async {
    final built = await makeTestController();
    final audio = FakeAudioCuePlayer();
    await pumpTrain(tester, settings: built.controller, audioCues: audio);

    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle();
    clock.advance(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(audio.played, [AudioCue.hold]);

    await tester.tap(find.text('Give up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    audio.played.clear();

    await built.controller.setAudioCuesEnabled(false);
    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle();
    clock.advance(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(audio.played, isEmpty);
  });

  testWidgets('leaving the timer without saving shows no snackbar', (
    tester,
  ) async {
    await pumpTrain(tester);
    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.byType(TimerScreen), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(statValue(tester, 'Best'), '0s');
    expect(statValue(tester, 'Today'), '0s');
  });
}
