import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import 'seal_mark.dart';
import 'theme.dart';

/// Branded splash: stamps the 馬步 seal on the ink ground while the database
/// opens, then replaces itself with [onReady]. A failed open shows a message
/// and a Retry action instead of spinning forever.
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
      backgroundColor: MabuTheme.ink,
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
                        // A seal pressed onto the page: it lands, it does not
                        // glow. The mark is hidden from the text scale, so it
                        // keeps its square at every font size.
                        _StampIn(
                          reduceMotion: MediaQuery.disableAnimationsOf(context),
                          child: const SealMark(size: 176),
                        ),
                        const SizedBox(height: 28),
                        Text('Mabu Workout', style: MabuTheme.wordmarkStyle),
                        if (_failed) ...[
                          const SizedBox(height: 24),
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              "Couldn't open your records.",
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

/// The seal presses into the page: it starts a shade large and settles,
/// with no glow and no shadow. Deleted entirely when motion is reduced.
class _StampIn extends StatelessWidget {
  const _StampIn({required this.reduceMotion, required this.child});

  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.scale(scale: 1.04 - 0.04 * value, child: child),
      ),
      child: child,
    );
  }
}
