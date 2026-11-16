import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import 'theme.dart';

/// Branded splash: shows the 馬步 mark on the night-dojo background while the
/// database opens, for at least two seconds, then replaces itself with
/// [onReady].
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.repo, required this.onReady});

  final SessionRepository repo;
  final Widget onReady;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _preload();
  }

  Future<void> _preload() async {
    await Future.wait([
      Future<void>.delayed(const Duration(seconds: 2)),
      widget.repo.db.database,
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => widget.onReady),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MabuTheme.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '馬步',
              style: TextStyle(
                fontSize: 96,
                fontWeight: FontWeight.bold,
                color: MabuTheme.primary,
                shadows: [
                  Shadow(
                    color: MabuTheme.primary.withValues(alpha: 0.45),
                    blurRadius: 40,
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Mabu Workout',
              style: TextStyle(
                fontSize: 24,
                letterSpacing: 1.2,
                color: MabuTheme.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
