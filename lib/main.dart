import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_database.dart';
import 'data/session_repository.dart';
import 'services/reminder_service.dart';
import 'services/settings_controller.dart';
import 'services/wakelock_service.dart';
import 'ui/shell_screen.dart';
import 'ui/splash_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase(path: await defaultDatabasePath());
  final repo = SessionRepository(db, clock: DateTime.now);
  final prefs = await SharedPreferences.getInstance();
  final controller = SettingsController(
    reminder: ReminderServiceImpl(),
    prefs: prefs,
  );
  runApp(
    MabuWorkoutApp(
      repo: repo,
      controller: controller,
      clock: DateTime.now,
      wakelock: WakelockServiceImpl(),
    ),
  );
}

class MabuWorkoutApp extends StatelessWidget {
  const MabuWorkoutApp({
    super.key,
    required this.repo,
    required this.controller,
    this.clock,
    this.wakelock,
  });

  final SessionRepository repo;
  final SettingsController controller;

  /// Injected by tests; production passes the real wall clock.
  final DateTime Function()? clock;
  final WakelockService? wakelock;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mabu Workout',
      theme: MabuTheme.dark,
      home: SplashScreen(
        repo: repo,
        onReady: ShellScreen(
          repo: repo,
          controller: controller,
          clock: clock,
          wakelock: wakelock,
        ),
      ),
    );
  }
}
