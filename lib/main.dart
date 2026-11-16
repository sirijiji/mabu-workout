import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_database.dart';
import 'data/session_repository.dart';
import 'ui/shell_screen.dart';
import 'ui/splash_screen.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase(path: await defaultDatabasePath());
  final repo = SessionRepository(db);
  await SharedPreferences.getInstance();
  runApp(MabuWorkoutApp(repo: repo));
}

class MabuWorkoutApp extends StatelessWidget {
  const MabuWorkoutApp({super.key, required this.repo});

  final SessionRepository repo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mabu Workout',
      theme: MabuTheme.light,
      home: SplashScreen(
        repo: repo,
        onReady: ShellScreen(repo: repo),
      ),
    );
  }
}
