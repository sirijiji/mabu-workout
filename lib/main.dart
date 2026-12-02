import 'dart:async';

import 'package:flutter/services.dart';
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
  // Draw behind the status and navigation bars; every screen is a dark
  // surface with a SafeArea, so the bars read as part of the app.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0x00000000),
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: Color(0x00000000),
    ),
  );
  final db = AppDatabase(path: await defaultDatabasePath());
  final repo = SessionRepository(db, clock: DateTime.now);
  final prefs = await SharedPreferences.getInstance();
  final controller = SettingsController(
    reminder: ReminderServiceImpl(),
    prefs: prefs,
  );
  // The OS drops scheduled alarms on reboot or update. Re-arm an enabled
  // reminder without delaying startup; a refusal is retried next launch.
  unawaited(controller.reconcile());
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
      // One paper tooth over every surface: the ground reads as fibrous ink
      // paper rather than flat charcoal, and no screen has to repeat it.
      builder: (context, child) => Stack(
        children: [
          child ?? const SizedBox.shrink(),
          const Positioned.fill(
            child: IgnorePointer(
              // Decoration only: screen readers should never land on it.
              child: ExcludeSemantics(
                child: Opacity(
                  opacity: 0.5,
                  child: Image(
                    image: AssetImage('assets/images/paper-grain.png'),
                    repeat: ImageRepeat.repeat,
                    fit: BoxFit.none,
                    filterQuality: FilterQuality.none,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
