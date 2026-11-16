import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/data/stats.dart';
import 'package:mabu_workout/ui/history_screen.dart';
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

  Future<void> pumpHistory(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: HistoryScreen(repo: repo))),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('empty state message', (tester) async {
    await pumpHistory(tester);
    expect(find.text('No holds yet. Hold your first mabu!'), findsOneWidget);
  });

  testWidgets('renders seeded days and bars', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await repo.insert(seconds: 60, startedAt: today.add(const Duration(hours: 8)));
    await repo.insert(seconds: 60, startedAt: today.add(const Duration(hours: 20)));

    await pumpHistory(tester);

    expect(find.text('${formatDate(today)} · 2:00'), findsOneWidget);
    expect(find.text('1:00'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byKey(const Key('day-bars')),
        matching: find.byType(Column),
      ),
      findsNWidgets(7),
    );
  });

  testWidgets('long-press deletes with confirm', (tester) async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 60,
      startedAt: DateTime(now.year, now.month, now.day, 9),
    );
    await pumpHistory(tester);
    expect(find.text('1:00'), findsOneWidget);

    await tester.longPress(find.text('1:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(await repo.allSessions(), isEmpty);
    expect(find.text('No holds yet. Hold your first mabu!'), findsOneWidget);
  });
}
