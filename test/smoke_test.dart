import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/main.dart';
import 'package:mabu_workout/services/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/fakes.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  testWidgets('app root shows the app name', (tester) async {
    final repo = SessionRepository(AppDatabase());
    final built = await makeTestController();
    await tester.pumpWidget(
      MabuWorkoutApp(repo: repo, controller: built.controller),
    );
    expect(find.text('Mabu Workout'), findsOneWidget);
    // Let the splash preload timer finish so no timer outlives the tree.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });

  testWidgets('launch surfaces a failed reminder re-arm', (tester) async {
    SharedPreferences.setMockInitialValues({
      'reminder_enabled': true,
      'reminder_hour': 7,
      'reminder_minute': 30,
    });
    final prefs = await SharedPreferences.getInstance();
    final reminder = FakeReminderService()..throwOnSchedule = true;
    final controller = SettingsController(reminder: reminder, prefs: prefs);
    final repo = SessionRepository(AppDatabase());

    await tester.pumpWidget(MabuWorkoutApp(repo: repo, controller: controller));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(
      find.text("Couldn't re-arm your reminder. It will retry next launch."),
      findsOneWidget,
    );
    expect(controller.reminderEnabled, isTrue);
  });
}
