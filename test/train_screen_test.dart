import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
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

  testWidgets('shows zeros on fresh install', (tester) async {
    await pumpTrain(tester);
    expect(statValue(tester, 'Best'), '0:00');
    expect(statValue(tester, 'Streak'), '0 days');
    expect(statValue(tester, 'Today'), '0:00');
    expect(find.text('START HOLD'), findsOneWidget);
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
    expect(statValue(tester, 'Best'), '2:00');
    expect(statValue(tester, 'Streak'), '2 days');
    expect(statValue(tester, 'Today'), '2:30');
  });

  testWidgets('yesterday only: streak counts it but today stays 0:00', (
    tester,
  ) async {
    final d = clock.now;
    await repo.insert(
      seconds: 120,
      startedAt: DateTime(d.year, d.month, d.day - 1, 20),
    );

    await pumpTrain(tester);
    expect(statValue(tester, 'Streak'), '1 day');
    expect(statValue(tester, 'Today'), '0:00');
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
    expect(find.text('Saved 0:30 hold'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
    expect(statValue(tester, 'Best'), '0:30');
    expect(statValue(tester, 'Today'), '0:30');
    expect(statValue(tester, 'Streak'), '1 day');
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
    expect(statValue(tester, 'Best'), '0:00');
    expect(statValue(tester, 'Today'), '0:00');
  });
}
