import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/content/stance_guide.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/models/guided_session_summary.dart';
import 'package:mabu_workout/services/audio_cue_service.dart';
import 'package:mabu_workout/ui/guided_session_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:mabu_workout/ui/timer_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  late SessionRepository repo;
  late FakeWakelock wakelock;
  late FakeClock clock;

  setUp(() {
    clock = FakeClock();
    wakelock = FakeWakelock();
    repo = SessionRepository(AppDatabase(), clock: () => clock.now);
  });

  Future<void> advance(WidgetTester tester, Duration d) async {
    clock.advance(d);
    await tester.pump(d);
  }

  Future<void> openSession(
    WidgetTester tester, {
    StanceLevel? level,
    void Function(bool returned, GuidedSessionSummary? summary)? onResult,
    AudioCuePlayer? audioCues,
    bool audioCuesEnabled = true,
  }) async {
    final chosen = level ?? stanceLevels.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  final summary = await Navigator.of(context)
                      .push<GuidedSessionSummary>(
                        MaterialPageRoute(
                          builder: (_) => GuidedSessionScreen(
                            repo: repo,
                            level: chosen,
                            clock: () => clock.now,
                            wakelock: wakelock,
                            audioCues: audioCues,
                            audioCuesEnabled: audioCuesEnabled,
                          ),
                        ),
                      );
                  onResult?.call(true, summary);
                },
                child: const Text('open session'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open session'));
    await tester.pumpAndSettle();
  }

  Future<void> completeSet(WidgetTester tester, {int holdSeconds = 30}) async {
    await advance(tester, const Duration(seconds: 5));
    await advance(tester, Duration(seconds: holdSeconds));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  test(
    'level 1 runs three sets with rest and later levels are single holds',
    () {
      final first = stanceLevels.first;
      expect(first.sessionSets, 3);
      expect(first.restSeconds, 45);
      for (final level in stanceLevels.skip(1)) {
        expect(level.sessionSets, 1, reason: 'Level ${level.number}');
        expect(level.restSeconds, 0, reason: 'Level ${level.number}');
      }
    },
  );

  testWidgets('level 1 runs three saved sets with rest and returns a summary', (
    tester,
  ) async {
    GuidedSessionSummary? result;
    var returned = false;
    await openSession(
      tester,
      onResult: (didReturn, summary) {
        returned = didReturn;
        result = summary;
      },
    );

    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('Set 1 of 3'), findsOneWidget);
    expect(find.text('Level 1 · target 30s'), findsOneWidget);

    await completeSet(tester, holdSeconds: 30);
    expect(await repo.allSessions(), hasLength(1));
    expect(find.text('Rest'), findsOneWidget);
    expect(find.text('Set 1 of 3 complete'), findsOneWidget);
    expect(find.text('Next: Set 2 of 3'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('rest-readout'))).data,
      '45s',
    );

    await tester.tap(find.text('Skip rest'));
    await tester.pumpAndSettle();
    expect(find.text('Set 2 of 3'), findsOneWidget);

    await completeSet(tester, holdSeconds: 25);
    expect(await repo.allSessions(), hasLength(2));
    expect(find.text('Set 2 of 3 complete'), findsOneWidget);
    expect(find.text('Next: Set 3 of 3'), findsOneWidget);

    await tester.tap(find.text('Skip rest'));
    await tester.pumpAndSettle();
    expect(find.text('Set 3 of 3'), findsOneWidget);

    await completeSet(tester, holdSeconds: 20);
    expect(await repo.allSessions(), hasLength(3));
    expect(find.text('Session complete'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-sets'))).data,
      '3 of 3',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-total'))).data,
      '1m 15s',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-best'))).data,
      '30s',
    );
    expect(
      find.text('Next milestone: Level 2 · First minute · 1m'),
      findsOneWidget,
    );
    expect(result, isNull);

    await tester.tap(find.byKey(const Key('summary-done')));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNotNull);
    expect(result!.completedSets, 3);
    expect(result!.totalSeconds, 75);
    expect(result!.bestSetSeconds, 30);
  });

  testWidgets('rest counts down and starts the next set automatically', (
    tester,
  ) async {
    await openSession(tester);
    await completeSet(tester, holdSeconds: 10);
    expect(find.text('Rest'), findsOneWidget);

    await advance(tester, const Duration(seconds: 44));
    expect(
      tester.widget<Text>(find.byKey(const Key('rest-readout'))).data,
      '1s',
    );

    await advance(tester, const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(TimerScreen), findsOneWidget);
    expect(find.text('Set 2 of 3'), findsOneWidget);
  });

  testWidgets('rest reaching zero cues rest over just before the next set', (
    tester,
  ) async {
    final audio = FakeAudioCuePlayer();
    await openSession(tester, audioCues: audio);
    await completeSet(tester, holdSeconds: 10);
    expect(audio.played, [AudioCue.hold]);

    await advance(tester, const Duration(seconds: 45));
    await tester.pumpAndSettle();

    expect(find.text('Set 2 of 3'), findsOneWidget);
    expect(audio.played, [AudioCue.hold, AudioCue.restOver]);
  });

  testWidgets('skipping rest does not cue rest over', (tester) async {
    final audio = FakeAudioCuePlayer();
    await openSession(tester, audioCues: audio);
    await completeSet(tester, holdSeconds: 10);

    await tester.tap(find.text('Skip rest'));
    await tester.pumpAndSettle();

    expect(find.text('Set 2 of 3'), findsOneWidget);
    expect(audio.played, [AudioCue.hold]);
  });

  testWidgets('audio off silences guided cues', (tester) async {
    final audio = FakeAudioCuePlayer();
    await openSession(tester, audioCues: audio, audioCuesEnabled: false);
    await completeSet(tester, holdSeconds: 30);

    await advance(tester, const Duration(seconds: 45));
    await tester.pumpAndSettle();

    expect(find.text('Set 2 of 3'), findsOneWidget);
    expect(audio.played, isEmpty);
  });

  testWidgets('a throwing audio player never interrupts rest or the next set', (
    tester,
  ) async {
    final audio = FakeAudioCuePlayer()..throwOnPlay = true;
    await openSession(tester, audioCues: audio);
    await completeSet(tester, holdSeconds: 10);

    await advance(tester, const Duration(seconds: 45));
    await tester.pumpAndSettle();

    expect(find.text('Set 2 of 3'), findsOneWidget);
  });

  testWidgets('ending during rest keeps saved sets and summarises them', (
    tester,
  ) async {
    GuidedSessionSummary? result;
    var returned = false;
    await openSession(
      tester,
      onResult: (didReturn, summary) {
        returned = didReturn;
        result = summary;
      },
    );
    await completeSet(tester, holdSeconds: 12);

    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();
    expect(find.text('Session ended'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-sets'))).data,
      '1 of 3',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-total'))).data,
      '12s',
    );
    expect(await repo.allSessions(), hasLength(1));

    await tester.tap(find.byKey(const Key('summary-done')));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result!.completedSets, 1);
    expect(result!.totalSeconds, 12);
  });

  testWidgets('system back during rest ends the session and keeps sets', (
    tester,
  ) async {
    GuidedSessionSummary? result;
    var returned = false;
    await openSession(
      tester,
      onResult: (didReturn, summary) {
        returned = didReturn;
        result = summary;
      },
    );
    await completeSet(tester, holdSeconds: 12);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Session ended'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-sets'))).data,
      '1 of 3',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-total'))).data,
      '12s',
    );
    expect(await repo.allSessions(), hasLength(1));

    await tester.tap(find.byKey(const Key('summary-done')));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result!.completedSets, 1);
    expect(result!.totalSeconds, 12);
  });

  testWidgets(
    'discarding a later set ends the session with earlier sets kept',
    (tester) async {
      GuidedSessionSummary? result;
      var returned = false;
      await openSession(
        tester,
        onResult: (didReturn, summary) {
          returned = didReturn;
          result = summary;
        },
      );
      await completeSet(tester, holdSeconds: 10);
      await tester.tap(find.text('Skip rest'));
      await tester.pumpAndSettle();
      expect(find.text('Set 2 of 3'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Session ended'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('summary-sets'))).data,
        '1 of 3',
      );
      expect(await repo.allSessions(), hasLength(1));

      await tester.tap(find.byKey(const Key('summary-done')));
      await tester.pumpAndSettle();
      expect(returned, isTrue);
      expect(result!.completedSets, 1);
    },
  );

  testWidgets('cancelling the first set leaves without a summary', (
    tester,
  ) async {
    GuidedSessionSummary? result;
    var returned = false;
    await openSession(
      tester,
      onResult: (didReturn, summary) {
        returned = didReturn;
        result = summary;
      },
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(returned, isTrue);
    expect(result, isNull);
    expect(await repo.allSessions(), isEmpty);
  });

  testWidgets('single-set guidance saves one set and shows next milestone', (
    tester,
  ) async {
    GuidedSessionSummary? result;
    await openSession(
      tester,
      level: stanceLevels[1],
      onResult: (_, summary) => result = summary,
    );

    expect(find.text('Set 1 of 1'), findsNothing);
    expect(find.text('Level 2 · target 1m'), findsOneWidget);

    await completeSet(tester, holdSeconds: 65);
    expect(find.text('Session complete'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-sets'))).data,
      '1 of 1',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('summary-best'))).data,
      '1m 5s',
    );
    expect(
      find.text('Next milestone: Level 3 · Steady three · 3m'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('summary-done')));
    await tester.pumpAndSettle();
    expect(result!.completedSets, 1);
    expect(result!.totalSeconds, 65);
  });

  testWidgets('rest and summary survive 2.0 text on a 360x640 phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await openSession(tester);
    await completeSet(tester, holdSeconds: 10);
    expect(tester.takeException(), isNull);
    expect(find.text('Rest'), findsOneWidget);

    await tester.ensureVisible(find.text('End session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Session ended'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('summary-done')));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const Key('summary-done'))).bottom,
      lessThanOrEqualTo(640),
    );
  });
}
