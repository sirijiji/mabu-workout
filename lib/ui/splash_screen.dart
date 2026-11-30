import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import 'theme.dart';

/// Branded splash: shows the 馬步 mark on the night-dojo background while the
/// database opens, then replaces itself with [onReady]. A failed open shows a
/// message and a Retry action instead of spinning forever.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.repo,
    required this.onReady,
    this.prepare,
  });

  final SessionRepository repo;
  final Widget onReady;

  /// What must be ready before the shell. Defaults to opening the database;
  /// tests inject a failing future to exercise the error state.
  final Future<void> Function()? prepare;

  /// Shortest brand beat. The native launch frame already covers engine start,
  /// so this stays well under a second.
  static const minimumDuration = Duration(milliseconds: 700);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _preload();
  }

  Future<void> _preload() async {
    try {
      await Future.wait([
        Future<void>.delayed(SplashScreen.minimumDuration),
        if (widget.prepare != null)
          widget.prepare!()
        else
          widget.repo.db.database,
      ]);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
      return;
    }
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute<void>(builder: (_) => widget.onReady));
  }

  void _retry() {
    setState(() => _failed = false);
    _preload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MabuTheme.bg,
      body: SafeArea(
        // At the 2.0 text scale the mark and the error copy outgrow a phone;
        // scroll instead of painting overflow stripes and losing Retry.
        child: LayoutBuilder(
          builder: (context, constraints) {
            const padding = 32.0;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(padding),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - padding * 2),
                ),
                child: IntrinsicHeight(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The mark stays on one line and scales down rather
                        // than wrapping into two stacked hanzi at large scales.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '馬步',
                            style: MabuTheme.markSplashStyle.copyWith(
                              shadows: [
                                Shadow(
                                  color: MabuTheme.primary.withValues(
                                    alpha: 0.45,
                                  ),
                                  blurRadius: 40,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('Mabu Workout', style: MabuTheme.wordmarkStyle),
                        if (_failed) ...[
                          const SizedBox(height: 24),
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              "Couldn't open your history.",
                              textAlign: TextAlign.center,
                              style: TextStyle(color: MabuTheme.muted),
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _retry,
                            child: const Text('Retry'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
