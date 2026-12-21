import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_database.dart';
import 'data/session_repository.dart';
import 'services/reminder_service.dart';
import 'services/settings_controller.dart';
import 'services/training_mode_controller.dart';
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
  final trainingMode = TrainingModeController(prefs: prefs);
  runApp(
    MabuWorkoutApp(
      repo: repo,
      controller: controller,
      trainingMode: trainingMode,
      clock: DateTime.now,
      wakelock: WakelockServiceImpl(),
    ),
  );
}

class MabuWorkoutApp extends StatefulWidget {
  const MabuWorkoutApp({
    super.key,
    required this.repo,
    required this.controller,
    this.trainingMode,
    this.clock,
    this.wakelock,
  });

  final SessionRepository repo;
  final SettingsController controller;
  final TrainingModeController? trainingMode;

  /// Injected by tests; production passes the real wall clock.
  final DateTime Function()? clock;
  final WakelockService? wakelock;

  @override
  State<MabuWorkoutApp> createState() => _MabuWorkoutAppState();
}

class _MabuWorkoutAppState extends State<MabuWorkoutApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final TrainingModeController _trainingMode;
  late final bool _ownsTrainingMode;

  @override
  void initState() {
    super.initState();
    _ownsTrainingMode = widget.trainingMode == null;
    _trainingMode = widget.trainingMode ?? TrainingModeController();
    unawaited(_reconcileReminder());
  }

  @override
  void dispose() {
    if (_ownsTrainingMode) _trainingMode.dispose();
    super.dispose();
  }

  /// The OS drops scheduled alarms on reboot or update, so re-arm an enabled
  /// reminder at launch. A refusal keeps the stored preference for the next
  /// launch and tells the user instead of leaving a silent gap.
  Future<void> _reconcileReminder() async {
    final ok = await widget.controller.reconcile();
    if (ok || !mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    _messengerKey.currentState?.showMaterialBanner(
      MaterialBanner(
        leading: const Icon(Icons.error_outline, color: MabuTheme.danger),
        content: Semantics(
          liveRegion: true,
          child: const Text(
            "Couldn't re-arm your reminder. It will retry next launch.",
          ),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                _messengerKey.currentState?.hideCurrentMaterialBanner(),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mabu Workout',
      scaffoldMessengerKey: _messengerKey,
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
        repo: widget.repo,
        onReady: ShellScreen(
          repo: widget.repo,
          controller: widget.controller,
          trainingMode: _trainingMode,
          clock: widget.clock,
          wakelock: widget.wakelock,
        ),
      ),
    );
  }
}
