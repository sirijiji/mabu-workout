import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../services/wakelock_service.dart';
import 'theme.dart';

/// Full-screen free-hold timer: 5 s get-ready countdown, then a drift-free
/// count-up (elapsed always recomputed from the injected clock, never
/// accumulated from ticks). Done saves, Give up discards.
class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key, required this.repo, this.wakelock, this.clock});

  final SessionRepository repo;
  final WakelockService? wakelock;
  final DateTime Function()? clock;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  static const _countdownStart = 5;

  late final WakelockService _wakelock;
  late final DateTime Function() _now;

  int _countdown = _countdownStart;
  bool _running = false;
  DateTime? _start;
  Duration _elapsed = Duration.zero;
  Duration? _frozen;
  bool _allowPop = false;
  int _best = 0;

  Timer? _countdownTimer;
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    _wakelock = widget.wakelock ?? WakelockServiceImpl();
    _now = widget.clock ?? DateTime.now;
    _fireAndForget(_wakelock.enable());
    _loadBest();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), _tickCountdown);
  }

  Future<void> _loadBest() async {
    final best = await widget.repo.bestSeconds();
    if (mounted) setState(() => _best = best);
  }

  void _tickCountdown(Timer timer) {
    setState(() => _countdown--);
    if (_countdown <= 0) {
      timer.cancel();
      _beginHold();
    }
  }

  void _beginHold() {
    setState(() {
      _running = true;
      _start = _now();
      _elapsed = Duration.zero;
    });
    _tickTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      setState(() => _elapsed = _now().difference(_start!));
    });
  }

  void _fireAndForget(Future<void> future) {
    future.catchError((_) {});
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _tickTimer?.cancel();
    _fireAndForget(_wakelock.disable());
    super.dispose();
  }

  Future<void> _save(Duration held) async {
    final seconds = max(1, held.inSeconds);
    await widget.repo.insert(seconds: seconds, startedAt: _start!);
    if (mounted) _popScreen();
  }

  void _popScreen() {
    _allowPop = true;
    Navigator.of(context).pop();
  }

  Future<void> _confirmDone() async {
    // Freeze first: the number in the dialog is the number that gets saved.
    _tickTimer?.cancel();
    final held = _elapsed;
    setState(() => _frozen = held);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text('Hold ${formatDuration(held.inSeconds)} — Save?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _popScreen();
            },
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _save(held);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmGiveUp() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text('Discard this hold?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _popScreen();
            },
            child: const Text('Discard'),
          ),
        ],
      ),
    );
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    _popScreen();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _frozen ?? _elapsed;
    return PopScope(
      // A running hold must not die on an accidental back gesture;
      // the countdown may be cancelled freely.
      canPop: !_running || _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _running) _confirmGiveUp();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: _running ? _buildRunning(context, shown) : _buildCountdown(context),
          ),
        ),
      ),
    );
  }

  Widget _buildCountdown(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Get into your 馬步', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 24),
        Text(
          '$_countdown',
          style: theme.textTheme.displayLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),
        TextButton(
          onPressed: _cancelCountdown,
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _buildRunning(BuildContext context, Duration shown) {
    final theme = Theme.of(context);
    final best = _best;
    final progress = best > 0
        ? (shown.inSeconds / best).clamp(0.0, 1.0)
        : 0.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 240,
          height: 240,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: progress,
                strokeWidth: 12,
                strokeCap: StrokeCap.round,
                backgroundColor: MabuTheme.surface,
                color: MabuTheme.primary,
              ),
              Center(
                child: Text(
                  formatDuration(shown.inSeconds),
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedButton(
              onPressed: _confirmGiveUp,
              child: const Text('Give up'),
            ),
            const SizedBox(width: 16),
            FilledButton(
              onPressed: _confirmDone,
              child: const Text('Done'),
            ),
          ],
        ),
      ],
    );
  }
}
