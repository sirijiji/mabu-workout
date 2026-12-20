import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/ui/shell_screen.dart';
import 'package:mabu_workout/ui/splash_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    // NoIsolate: the isolate-based factory never completes under fake-async
    // pumps, so a splash awaiting the DB would hang forever in widget tests.
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('splash navigates to shell after preload', (tester) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          repo: repo,
          onReady: ShellScreen(repo: repo, controller: built.controller),
        ),
      ),
    );
    expect(find.text('Mabu Workout'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(IndexedStack),
        matching: find.text('START HOLD'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('bottom tab switches page', (tester) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );
    expect(
      find.descendant(
        of: find.byType(IndexedStack),
        matching: find.text('START HOLD'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsWidgets);
  });

  testWidgets('tabs live-refresh when a hold is saved', (tester) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );
    expect(find.text('0 days'), findsOneWidget);

    // A hold recorded while the shell is mounted (e.g. from the timer route).
    await repo.insert(seconds: 60, startedAt: DateTime.now());
    await tester.pumpAndSettle();

    // Train reflects it without a restart...
    expect(find.text('1:00'), findsWidgets);
    // ...and History shows the row.
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('1:00')),
      findsOneWidget,
    );
    expect(find.text('No holds yet.'), findsNothing);
  });

  testWidgets('empty history offers a start action that switches to Train', (
    tester,
  ) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('Start a hold'), findsOneWidget);

    await tester.tap(find.text('Start a hold'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(IndexedStack),
        matching: find.text('START HOLD'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Train uses the stance glyph, not the accessibility icon', (
    tester,
  ) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );

    expect(find.byIcon(Icons.accessibility_new), findsNothing);
    expect(find.byKey(const Key('stance-nav-icon')), findsOneWidget);
  });

  testWidgets('expanded windows get a navigation rail, not a bottom bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byKey(const Key('stance-nav-icon')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(find.text('History'), findsWidgets);
  });
}
