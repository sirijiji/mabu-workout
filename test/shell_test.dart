import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/content/stance_guide.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/services/training_mode_controller.dart';
import 'package:mabu_workout/ui/shell_screen.dart';
import 'package:mabu_workout/ui/splash_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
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
    await tester.pumpAndSettle();
    expect(find.text('0 days'), findsOneWidget);

    // A hold recorded while the shell is mounted (e.g. from the timer route).
    await repo.insert(seconds: 60, startedAt: DateTime.now());
    await tester.pumpAndSettle();

    // Train reflects it without a restart...
    expect(find.text('1m'), findsWidgets);
    // ...and History shows the row.
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('1m')),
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

  testWidgets('Guide tab opens the stance guide', (tester) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();

    expect(find.text(stanceIntro), findsOneWidget);
    expect(find.text('START HOLD'), findsNothing);
  });

  testWidgets('a level chosen in Guide appears on Train', (tester) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    final mode = TrainingModeController();
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: ShellScreen(
          repo: repo,
          controller: built.controller,
          trainingMode: mode,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Levels'));
    await tester.pumpAndSettle();

    final follow = find.descendant(
      of: find.byKey(const Key('guide-level-1')),
      matching: find.text('Follow this level'),
    );
    await tester.ensureVisible(follow);
    await tester.pumpAndSettle();
    await tester.tap(follow);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();
    // Switch back to Train through the first destination.
    await tester.tap(find.text('Train').last);
    await tester.pumpAndSettle();

    expect(mode.guidedLevel, 1);
    expect(find.text('Level 1 · Learn the shape'), findsOneWidget);
  });

  testWidgets('Guide keeps an open FAQ when switching tabs', (tester) async {
    usePhoneSize(tester);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(stanceFaq.first.question));
    await tester.pumpAndSettle();
    await tester.tap(find.text(stanceFaq.first.question));
    await tester.pumpAndSettle();
    expect(find.text(stanceFaq.first.answer), findsOneWidget);

    await tester.tap(find.byIcon(Icons.history));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();

    expect(find.text(stanceFaq.first.answer), findsOneWidget);
  });

  testWidgets('rail includes Guide without overflow in 2.0 landscape', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 360);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: ShellScreen(repo: repo, controller: built.controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.menu_book_outlined));
    await tester.pumpAndSettle();
    expect(find.text(stanceIntro), findsOneWidget);
    expect(tester.takeException(), isNull);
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
