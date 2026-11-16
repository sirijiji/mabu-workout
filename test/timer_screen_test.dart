import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/services/wakelock_service.dart';
import 'package:mabu_workout/ui/timer_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Mutable clock the test advances manually — flutter_test fakes timers but
/// not DateTime.now(), so time must enter the widget through injection.
class FakeClock {
  DateTime now = DateTime(2026, 11, 16, 7, 30);
  void advance(Duration d) => now = now.add(d);
}

class FakeWakelock implements WakelockService {
  int enabledCalls = 0;
  int disabledCalls = 0;

  @override
  Future<void> enable() async => enabledCalls++;

  @override
  Future<void> disable() async => disabledCalls++;
}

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

  testWidgets('save after countdown writes session', (tester) async {
    await pumpTimer(tester);
    expect(find.textContaining('Get into your'), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('0:00'), findsOneWidget);

    clock.advance(const Duration(minutes: 1, seconds: 1));
    await tester.pump(const Duration(milliseconds: 200));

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
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Give up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(await repo.allSessions(), isEmpty);
  });

  testWidgets('done freezes the hold — later time is not saved', (tester) async {
    await pumpTimer(tester);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    clock.advance(const Duration(minutes: 1, seconds: 1));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Time keeps passing while the user reads the dialog.
    clock.advance(const Duration(seconds: 10));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect((await repo.allSessions()).single.seconds, 61);
  });

  testWidgets('system back while running asks before discarding',
      (tester) async {
    await pumpTimer(tester);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Discard this hold?'), findsOneWidget);
    expect(await repo.allSessions(), isEmpty);
  });
}
