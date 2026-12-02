import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/ui/shell_screen.dart';
import 'package:mabu_workout/ui/splash_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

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

  Future<Widget> buildApp() async {
    final built = await makeTestController();
    return MaterialApp(
      theme: MabuTheme.dark,
      home: SplashScreen(
        repo: repo,
        onReady: ShellScreen(
          repo: repo,
          controller: built.controller,
          clock: () => clock.now,
          wakelock: FakeWakelock(),
        ),
      ),
    );
  }

  testWidgets('splash shows the mark on the night background', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(await buildApp());
    await tester.pump();
    // Splash-only widgets: the trailing tagline and the mark's own Scaffold.
    expect(find.text('Mabu Workout'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, MabuTheme.ink);
    expect(find.byType(NavigationBar), findsNothing);

    // Let the minimum splash beat finish so the test ends with no pending work.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('splash holds for its minimum beat, then replaces itself', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(await buildApp());
    await tester.pump(const Duration(milliseconds: 650));
    // Still on the splash just before the 700 ms mark.
    expect(find.text('Mabu Workout'), findsOneWidget);
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('START HOLD'), findsOneWidget);
    // The splash was replaced, not stacked, so back leaves the app.
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('Mabu Workout'), findsNothing);
  });

  testWidgets('a busy database delays the shell but never crashes', (
    tester,
  ) async {
    usePhoneSize(tester);
    // The DB is opened and queried before the shell appears.
    await repo.insert(seconds: 42, startedAt: clock.now);

    await tester.pumpWidget(await buildApp());
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    // Stats are live on the first frame of the shell.
    expect(find.text('0:42'), findsWidgets);
  });

  testWidgets('a failed database open offers a retry, not an endless splash', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: SplashScreen(
          repo: repo,
          onReady: const SizedBox(),
          prepare: () async => throw Exception('database unavailable'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't open your records."), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byType(SplashScreen), findsOneWidget);
  });

  testWidgets('the Android back button is the system pop route', (
    tester,
  ) async {
    usePhoneSize(tester);
    await tester.pumpWidget(await buildApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);

    // This is the message Android sends for the back gesture. The shell is the
    // root route, so Flutter reports it unhandled (reply `false`) and Android
    // finishes the activity — no in-app route swallows the press.
    Object? reply;
    final handled = await tester.binding.defaultBinaryMessenger
        .handlePlatformMessage(
          SystemChannels.navigation.name,
          SystemChannels.navigation.codec.encodeMethodCall(
            const MethodCall('popRoute'),
          ),
          (data) => reply = data,
        );
    await tester.pumpAndSettle();

    expect(handled, isNotNull, reason: 'the engine gets a reply');
    expect(
      SystemChannels.navigation.codec.decodeEnvelope(reply! as ByteData),
      isFalse,
      reason: 'root route, so the system backs out of the app',
    );
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
