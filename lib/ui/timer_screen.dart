import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';
import '../services/wakelock_service.dart';
import 'theme.dart';

/// Full-screen free-hold timer.
///
/// 5 s "get into your 馬步" countdown, then a drift-free count-up: elapsed is
/// always `clock() - holdStart`, never accumulated from ticks. The ring fills
/// against the personal best and turns green with "NEW RECORD" once the hold
/// passes it. Done freezes the duration first and then asks "Hold m:ss — Save?".
class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.repo,
    this.wakelock,
    this.clock,
    this.getReady = const Duration(seconds: 5),
  });

  final SessionRepository repo;

  /// Null → [WakelockServiceImpl]. Failures never interrupt a hold.
  final WakelockService? wakelock;

  /// Null → [DateTime.now]. Tests inject a clock they advance explicitly.
  final DateTime Function()? clock;

  final Duration getReady;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  static const _tickInterval = Duration(milliseconds: 200);

  late final WakelockService _wakelock;
  late final DateTime Function() _now;

  /// When the countdown ends and the hold starts.
  late DateTime _holdStart;
  DateTime? _frozenAt;

  bool _running = false;

  /// Last positive elapsed seen — never rewinds if the clock does.
  Duration _elapsed = Duration.zero;

  /// True while the Done / Give-up dialog is on screen.
  bool _dialogOpen = false;

  /// Wraps the whole screen so "Save" can pop exactly this route even when the
  /// timer sits inside a nested navigator.
  final GlobalKey _screenKey = GlobalKey();

  bool _allowPop = false;
  bool _saved = false;
  int _best = 0;

  Timer? _tickTimer;

  /// The duration being decided. Done on the very first frame (elapsed 0)
  /// still counts as a hold — sub-second taps clamp to one second.
  Duration get _held => _frozenAt?.difference(_holdStart) ?? _elapsed;



  @override
  void initState() {
    super.initState();
    _wakelock = widget.wakelock ?? WakelockServiceImpl();
    _now = widget.clock ?? DateTime.now;
    _holdStart = _now().add(widget.getReady);
    _enableWakelock();
    _loadBest();
    _tickTimer = Timer.periodic(_tickInterval, (_) => _tick());
  }

  /// Best effort, twice — a failed wakelock must never interrupt the hold.
  void _enableWakelock() {
    Future<void> attempt(int remaining) async {
      try {
        await _wakelock.enable();
      } catch (_) {
        if (remaining > 0) unawaited(attempt(remaining - 1));
      }
    }

    unawaited(attempt(1));
  }

  Future<void> _loadBest() async {
    final best = await widget.repo.bestSeconds();
    if (mounted) setState(() => _best = best);
  }

  void _tick() {
    if (_frozenAt != null) return;
    _elapse(_now());
  }

  void _elapse(DateTime now) {
    if (now.isBefore(_holdStart)) {
      setState(() {
        _running = false;
        _elapsed = Duration.zero;
      });
      return;
    }
    setState(() {
      _running = true;
      final elapsed = now.difference(_holdStart);
      if (elapsed > _elapsed) _elapsed = elapsed;
    });
  }

  int _countdownValue() {
    final left = _holdStart.difference(_now());
    return max(0, (left.inMilliseconds / 1000).ceil());
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    unawaited(_disableWakelock());
    super.dispose();
  }

  Future<void> _disableWakelock() async {
    try {
      await _wakelock.disable();
    } catch (_) {
      // Releasing the wakelock is best effort too.
    }
  }

  Future<void> _save(Duration held) async {
    if (_saved) return;
    _saved = true;
    try {
      final saved = await widget.repo.insert(
        seconds: max(1, held.inSeconds),
        startedAt: _holdStart,
      );
      if (mounted) _popScreen(saved);
    } catch (_) {
      _saved = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't save this hold. Try again.")),
        );
      }
    }
  }

  void _popScreen([Session? saved]) {
    _allowPop = true;
    final screen = _screenKey.currentContext;
    if (mounted && screen != null) {
      Navigator.of(screen).pop(saved);
    } else {
      Navigator.of(context).maybePop(saved);
    }
  }

  Future<void> _confirmDone() async {
    if (_frozenAt != null || _dialogOpen) return;
    // Freeze first: the number in the dialog is the number that gets saved,
    // whatever the clock does while the user decides.
    setState(() {
      _frozenAt = _now();
      _dialogOpen = true;
    });
    final held = _held;
    final choice = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save hold'),
        content: Text('Hold ${formatDuration(held.inSeconds)} — Save?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _dialogOpen = false;
    if (choice == true) {
      await _save(held);
    } else {
      _popScreen();
    }
  }

  Future<void> _confirmGiveUp() async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text('Discard this hold?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _dialogOpen = false;
    if (discard == true) _popScreen();
  }

  @override
  Widget build(BuildContext context) {
    // The countdown is as clock-driven as the hold: even before the first
    // tick fires, a repaint past the start instant shows the hold.
    if (_frozenAt == null) _elapse(_now());
    final shown = _frozenAt == null ? _elapsed : _held;
    return PopScope(
      // A running hold must not die on an accidental back gesture; the
      // countdown may be cancelled freely.
      canPop: !_running || _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _running) _confirmGiveUp();
      },
      child: Scaffold(
        key: _screenKey,
        body: SafeArea(
          child: _running
              ? _RunningView(
                  elapsed: shown,
                  best: _best,
                  now: _now,
                  onDone: _confirmDone,
                  onGiveUp: _confirmGiveUp,
                )
              : _CountdownView(
                  remaining: _countdownValue(),
                  total: widget.getReady,
                  onCancel: _popScreen,
                ),
        ),
      ),
    );
  }
}

class _CountdownView extends StatelessWidget {
  const _CountdownView({
    required this.remaining,
    required this.total,
    required this.onCancel,
  });

  final int remaining;
  final Duration total;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Get into your 馬步',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontFamilyFallback: MabuTheme.cjkFallback,
              fontSize: 28,
              color: MabuTheme.text,
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                // Drains from full to empty as the countdown runs. Implicit
                // (one-shot) transitions only.
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    end: (remaining / max(1, total.inSeconds)).clamp(0.0, 1.0),
                  ),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  builder: (context, value, _) => CircularProgressIndicator(
                    value: value,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: MabuTheme.surface,
                    color: MabuTheme.primary,
                  ),
                ),
                Center(
                  child: Text(
                    '$remaining',
                    // Same key as the hold readout: "the big number" is one
                    // widget across both phases.
                    key: const Key('main-readout'),
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontSize: 96,
                      height: 1,
                      color: MabuTheme.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          TextButton(
            onPressed: onCancel,
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({
    required this.elapsed,
    required this.best,
    required this.now,
    required this.onDone,
    required this.onGiveUp,
  });

  final Duration elapsed;
  final int best;
  final DateTime Function() now;
  final VoidCallback onDone;
  final VoidCallback onGiveUp;

  int get _seconds => elapsed.inSeconds;

  /// Past the personal best strictly — a tie is not a record.
  bool get _isRecord => _seconds > best;

  /// No best yet → the hold itself is the measure: the ring fills every
  /// [firstRecordTarget] seconds until a record exists.
  static const firstRecordTarget = 60;

  double get _progress {
    if (best > 0) return (elapsed.inMilliseconds / (best * 1000)).clamp(0, 1);
    return (elapsed.inMilliseconds / (firstRecordTarget * 1000)).clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _isRecord ? MabuTheme.success : MabuTheme.primary;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 280,
            height: 280,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _progress),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              builder: (context, value, _) => Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  // Soft halo behind the ring.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.25),
                          blurRadius: 64,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                  ),
                  CircularProgressIndicator(
                    value: value,
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    strokeAlign: CircularProgressIndicator.strokeAlignInside,
                    backgroundColor: MabuTheme.surface,
                    // Crossfade handled by the enclosing implicit animation,
                    // so the colour is exact as soon as the hold turns into a
                    // record.
                    color: accent,
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatDuration(_seconds),
                          key: const Key('main-readout'),
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontSize: 76,
                            height: 1,
                            color: MabuTheme.text,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        AnimatedOpacity(
                          opacity: _isRecord ? 1 : 0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                          child: Text(
                            'NEW RECORD',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: MabuTheme.success,
                              letterSpacing: 3,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          best > 0
                              ? 'Best ${formatDuration(best)}'
                              : 'First hold',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: MabuTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 48),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton(
                onPressed: onGiveUp,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(140, 52),
                  foregroundColor: MabuTheme.muted,
                  side: const BorderSide(color: MabuTheme.border),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Give up'),
              ),
              const SizedBox(width: 16),
              FilledButton(
                onPressed: onDone,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(140, 52),
                  backgroundColor: accent,
                ),
                child: const Text('Done'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
