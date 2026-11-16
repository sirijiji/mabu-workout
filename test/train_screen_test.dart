import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/ui/train_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  late SessionRepository repo;

  setUp(() {
    repo = SessionRepository(AppDatabase());
  });

  testWidgets('shows zeros on fresh install', (tester) async {
    await tester.pumpWidget(MaterialApp(home: TrainScreen(repo: repo)));
    await tester.pumpAndSettle();
    expect(find.text('0:00'), findsWidgets);
    expect(find.text('0 d'), findsOneWidget);
    expect(find.text('START HOLD'), findsOneWidget);
  });

  testWidgets('shows stats and refreshes after route pop', (tester) async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 60,
      startedAt: DateTime(now.year, now.month, now.day, 8),
    );
    await repo.insert(
      seconds: 90,
      startedAt: DateTime(now.year, now.month, now.day, 20),
    );

    await tester.pumpWidget(MaterialApp(home: TrainScreen(repo: repo)));
    await tester.pumpAndSettle();
    expect(find.text('1:30'), findsOneWidget); // best
    expect(find.text('1 d'), findsOneWidget); // streak
    expect(find.text('2:30'), findsOneWidget); // today

    await tester.tap(find.text('START HOLD'));
    await tester.pumpAndSettle(); // timer route is up

    // Add another hold while the timer route is open.
    await repo.insert(seconds: 60, startedAt: now);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(find.text('3:30'), findsOneWidget); // reloaded today total
    expect(find.text('1:30'), findsOneWidget); // best unchanged
  });
}
