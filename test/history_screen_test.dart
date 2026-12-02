import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/data/stats.dart';
import 'package:mabu_workout/ui/history_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

/// The seven day slots of the week chart, oldest first, today last.
Finder chartBars() => find.descendant(
  of: find.byKey(const Key('day-bars')),
  matching: find.byKey(const Key('day-bar')),
);

/// Painted height of the [index]-th chart bar (0 = six days ago, 6 = today).
/// Read from the bar's own box: `getSize` would resolve to the enclosing
/// column (identical x, wider), and the bar `Container` hugs its child.
double barHeight(WidgetTester tester, int index) =>
    (chartBars().at(index).evaluate().single.renderObject! as RenderBox)
        .size
        .height;

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  late SessionRepository repo;
  late FakeClock clock;

  setUp(() {
    clock = FakeClock();
    repo = SessionRepository(AppDatabase(), clock: () => clock.now);
  });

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

  DateTime at(int hours) {
    final d = clock.now;
    return DateTime(d.year, d.month, d.day, hours);
  }

  testWidgets('fresh install: chart above an empty state', (tester) async {
    await pumpHistory(tester);

    // The chart is always there — seven zero-height stubs for a new user.
    expect(chartBars(), findsNWidgets(7));
    expect(find.text('No holds yet.'), findsOneWidget);
    // ...and the empty message sits below the chart.
    final chartBottom = tester
        .getBottomLeft(find.byKey(const Key('day-bars')))
        .dy;
    final emptyTop = tester.getTopLeft(find.text('No holds yet.')).dy;
    expect(emptyTop, greaterThan(chartBottom));
  });

  testWidgets('renders day groups and the chart total', (tester) async {
    await repo.insert(seconds: 60, startedAt: at(8));
    await repo.insert(seconds: 60, startedAt: at(20));
    final today = DateTime(clock.now.year, clock.now.month, clock.now.day);

    await pumpHistory(tester);

    expect(find.text('${formatDate(today)}, 2:00 total'), findsOneWidget);
    expect(find.text('1:00'), findsNWidgets(2));
    expect(chartBars(), findsNWidgets(7));
  });

  testWidgets('today and yesterday heights follow the totals', (tester) async {
    await repo.insert(seconds: 20, startedAt: at(8));
    final yesterday = at(8).subtract(const Duration(days: 1));
    await repo.insert(seconds: 60, startedAt: yesterday);

    await pumpHistory(tester);

    expect(chartBars(), findsNWidgets(7));
    // Index 5 is yesterday (60 s → the full 48 px), index 6 is today
    // (20 s → a third of that).
    expect(barHeight(tester, 5), 48);
    expect(barHeight(tester, 6), closeTo(16, 0.5));
    // The scale follows the recent total, not calendar days.
    expect(barHeight(tester, 5), closeTo(barHeight(tester, 6) * 3, 0.5));
  });

  testWidgets('holds only from other days leave today as a zero stub', (
    tester,
  ) async {
    await repo.insert(
      seconds: 400,
      startedAt: at(8).subtract(const Duration(days: 3)),
    );

    await pumpHistory(tester);

    expect(barHeight(tester, 6), 2);
    expect(barHeight(tester, 3), 48);
  });

  testWidgets('long-press asks, cancel keeps the hold', (tester) async {
    await repo.insert(seconds: 60, startedAt: at(9));
    await pumpHistory(tester);

    // The chart prints today's total too, so target the row itself.
    final row = find.descendant(
      of: find.byType(ListTile),
      matching: find.text('1:00'),
    );
    await tester.longPress(row);
    await tester.pumpAndSettle();
    expect(find.text('Delete this hold?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect((await repo.allSessions()).single.seconds, 60);
    expect(row, findsOneWidget);
  });

  testWidgets('long-press then delete removes it and empties the day', (
    tester,
  ) async {
    await repo.insert(seconds: 60, startedAt: at(9));
    await pumpHistory(tester);
    final row = find.descendant(
      of: find.byType(ListTile),
      matching: find.text('1:00'),
    );
    expect(row, findsOneWidget);

    await tester.longPress(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(await repo.allSessions(), isEmpty);
    expect(find.text('No holds yet.'), findsOneWidget);
    // The chart survives the emptied history.
    expect(chartBars(), findsNWidgets(7));
  });

  testWidgets('each bar speaks its weekday and its total', (tester) async {
    await repo.insert(seconds: 60, startedAt: at(9));
    final semantics = tester.ensureSemantics();
    await pumpHistory(tester);

    // Clock is fixed on Monday 2026-11-16.
    expect(find.bySemanticsLabel('Last 7 days'), findsOneWidget);
    expect(find.bySemanticsLabel('Monday, 1 minute'), findsOneWidget);
    expect(find.bySemanticsLabel('Sunday, no holds'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('delete is visible without discovering the long-press', (
    tester,
  ) async {
    await repo.insert(seconds: 60, startedAt: at(9));
    await pumpHistory(tester);

    await tester.tap(find.byTooltip('Delete hold'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this hold?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await repo.allSessions(), isEmpty);
  });

  testWidgets('a hold saved elsewhere appears without a restart', (
    tester,
  ) async {
    await pumpHistory(tester);
    expect(find.text('No holds yet.'), findsOneWidget);

    await repo.insert(seconds: 45, startedAt: at(7));
    await tester.pumpAndSettle();

    // The chart and the row both show 0:45; the list gained a hold.
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('0:45')),
      findsOneWidget,
    );
    expect(find.text('No holds yet.'), findsNothing);
  });

  testWidgets('the header shows while history loads', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(
          body: HistoryScreen(repo: repo, clock: () => clock.now),
        ),
      ),
    );
    // First frame: before the database futures resolve.
    expect(find.text('History'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pumpAndSettle();
  });

  testWidgets("the chart prints each day's duration for sighted users", (
    tester,
  ) async {
    await repo.insert(seconds: 60, startedAt: at(9));
    await pumpHistory(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('day-bars')),
        matching: find.text('1:00'),
      ),
      findsOneWidget,
    );
    // A day with no holds keeps its slot but prints no number.
    expect(
      find.descendant(
        of: find.byKey(const Key('day-bars')),
        matching: find.text('0:00'),
      ),
      findsNothing,
    );
  });
}
