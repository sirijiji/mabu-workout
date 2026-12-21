import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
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
/// passes it. Done freezes the duration first and then asks "Hold m:ss. Save?".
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
  /// The countdown needs a sub-second tick to cross its end promptly; the
  /// hold itself is seconds-granular, so it ticks once per second. Elapsed
  /// time is always derived from the clock, never accumulated from ticks.
  static const _countdownTick = Duration(milliseconds: 200);
  static const _holdTick = Duration(seconds: 1);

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

  /// The record cue fires once per hold, the first time the count passes the
  /// best. Without the latch every tick past the best would buzz.
  bool _recordCueSent = false;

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
    _tickTimer = Timer.periodic(_countdownTick, (_) => _tick());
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
    final wasRunning = _running;
    setState(() {
      _running = true;
      final elapsed = now.difference(_holdStart);
      if (elapsed > _elapsed) _elapsed = elapsed;
    });
    if (!wasRunning) {
      // A short tap confirms the stance has begun without interrupting it.
      unawaited(HapticFeedback.selectionClick());
      _startHoldTicks();
    }
    // A tie is not a record, so the count must strictly pass the best.
    if (!_recordCueSent && _elapsed.inSeconds > _best) {
      _recordCueSent = true;
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  /// The countdown is over: slow the timer to the readout's resolution for
  /// the rest of the hold.
  void _startHoldTicks() {
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(_holdTick, (_) => _tick());
  }

  int _countdownValue() {
    final left = _holdStart.difference(_now());
    return math.max(0, (left.inMilliseconds / 1000).ceil());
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
        seconds: math.max(1, held.inSeconds),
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
    if (_dialogOpen) return;
    // Freeze first: the number in the dialog is the number that gets saved,
    // whatever the clock does while the user decides. A failed save keeps the
    // hold frozen, so Done can reopen this dialog and retry that same value.
    if (_frozenAt == null) {
      setState(() {
        _frozenAt = _now();
        _dialogOpen = true;
      });
    } else {
      setState(() => _dialogOpen = true);
    }
    final held = _held;
    final choice = await showDialog<bool>(
      context: context,
      // An outside tap must never dismiss the only chance to save the hold.
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Save hold'),
        content: Text('Hold ${formatDuration(held.inSeconds)}. Save?'),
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
    } else if (choice == false) {
      // Only the explicit Discard action leaves the timer.
      _popScreen();
    }
    // A system Back dismisses the dialog with null: stay on the frozen hold so
    // Done can reopen the same decision.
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
    // Android's Remove animations setting cuts every decorative tween.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
                  reduceMotion: reduceMotion,
                  onDone: _confirmDone,
                  onGiveUp: _confirmGiveUp,
                )
              : _CountdownView(
                  remaining: _countdownValue(),
                  total: widget.getReady,
                  reduceMotion: reduceMotion,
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
    required this.reduceMotion,
    required this.onCancel,
  });

  final int remaining;
  final Duration total;
  final bool reduceMotion;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = 24.0;
        const cueSize = 72.0;
        // On a short window the countdown keeps its ring and Cancel only; the
        // pose cue yields rather than pushing them into a scroll.
        final showCue = constraints.maxHeight >= 520;
        final ringSize = math.min(
          220.0,
          math.max(0.0, constraints.maxWidth - padding * 2),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.all(padding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - padding * 2),
            ),
            // The scroll view hands the column a loose width, so it would
            // shrink-wrap to its widest child and sit against the left edge.
            // Center gives it the full window to centre itself in.
            child: Center(
              child: IntrinsicHeight(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Get into your 馬步',
                      textAlign: TextAlign.center,
                      style: MabuTheme.headlineStyle.copyWith(
                        fontFamilyFallback: MabuTheme.cjkFallback,
                      ),
                    ),
                    if (showCue) ...[
                      const SizedBox(height: 12),
                      // A smaller, dimmer stance cue teaches the pose while
                      // the countdown gives the user time to settle into it.
                      _StanceShadow(
                        size: cueSize,
                        reduceMotion: reduceMotion,
                        dim: true,
                      ),
                      const SizedBox(height: 20),
                    ] else
                      const SizedBox(height: 32),
                    SizedBox(
                      width: ringSize,
                      height: ringSize,
                      child: Stack(
                        fit: StackFit.expand,
                        alignment: Alignment.center,
                        children: [
                          // The number is the countdown; the ring is decoration
                          // and stays out of the semantics tree.
                          ExcludeSemantics(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                end: (remaining / math.max(1, total.inSeconds))
                                    .clamp(0.0, 1.0),
                              ),
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 400),
                              curve: Curves.easeOut,
                              builder: (context, value, _) =>
                                  CircularProgressIndicator(
                                    value: value,
                                    strokeWidth: 8,
                                    backgroundColor: MabuTheme.surface,
                                    color: MabuTheme.cinnabar,
                                  ),
                            ),
                          ),
                          Center(
                            child: Padding(
                              padding: EdgeInsets.all(ringSize * 0.18),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '$remaining',
                                  // Same key as the hold readout: "the big
                                  // number" is one widget across both phases.
                                  key: const Key('main-readout'),
                                  style: MabuTheme.displayStyle,
                                ),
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
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({
    required this.elapsed,
    required this.best,
    required this.reduceMotion,
    required this.onDone,
    required this.onGiveUp,
  });

  final Duration elapsed;
  final int best;
  final bool reduceMotion;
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
    final accent = _isRecord ? MabuTheme.celadon : MabuTheme.cinnabar;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          children: [
            // The ring yields to the actions: in landscape or at a large font
            // scale it shrinks instead of pushing Done off screen. While the
            // hold runs, the stance shadow joins the ring: stacked above it
            // when the window is tall, beside it when the window is short but
            // wide, and only hidden when neither pairing fits.
            Expanded(
              child: LayoutBuilder(
                builder: (context, ringConstraints) {
                  const stanceSize = 96.0;
                  const stackedGap = 16.0;
                  const sideGap = 24.0;
                  const minStackedRing = 200.0;
                  const minSideRing = 160.0;
                  final width = ringConstraints.maxWidth;
                  final height = ringConstraints.maxHeight;
                  final stacked =
                      height >= stanceSize + stackedGap + minStackedRing;
                  final sideBySide =
                      !stacked && width >= stanceSize + sideGap + minSideRing;
                  final double ringSize;
                  if (stacked) {
                    ringSize = math.min(
                      280.0,
                      math.min(width, height - stanceSize - stackedGap),
                    );
                  } else if (sideBySide) {
                    ringSize = math.min(
                      280.0,
                      math.min(height, width - stanceSize - sideGap),
                    );
                  } else {
                    ringSize = math.min(280.0, math.min(width, height));
                  }
                  final ring = SizedBox(
                    width: ringSize,
                    height: ringSize,
                    child: _HoldingRing(
                      size: ringSize,
                      progress: _progress,
                      accent: accent,
                      elapsed: elapsed,
                      best: best,
                      isRecord: _isRecord,
                      reduceMotion: reduceMotion,
                    ),
                  );
                  final shadow = _StanceShadow(
                    size: stanceSize,
                    reduceMotion: reduceMotion,
                  );
                  final Widget content;
                  if (stacked) {
                    content = Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        shadow,
                        const SizedBox(height: stackedGap),
                        ring,
                      ],
                    );
                  } else if (sideBySide) {
                    content = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        shadow,
                        const SizedBox(width: sideGap),
                        ring,
                      ],
                    );
                  } else {
                    content = ring;
                  }
                  return Center(child: content);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 12,
                children: [
                  OutlinedButton(
                    onPressed: onGiveUp,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(140, 52),
                      foregroundColor: MabuTheme.muted,
                      side: const BorderSide(color: MabuTheme.controlBorder),
                    ),
                    child: const Text('Give up'),
                  ),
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
            ),
          ],
        );
      },
    );
  }
}

/// The stance shadow: a paper-toned silhouette of a horse stance, treated as a
/// figure on the hall wall. It appears as a dim cue during the countdown and
/// at full strength while the hold runs. Decorative only, so it stays out of
/// semantics. It fades in once per phase; reduced motion shows it immediately.
class _StanceShadow extends StatelessWidget {
  const _StanceShadow({
    required this.size,
    required this.reduceMotion,
    this.dim = false,
  });

  final double size;
  final bool reduceMotion;
  final bool dim;

  static const asset = 'assets/images/mabu-stance.png';

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      asset,
      key: const Key('stance-shadow'),
      width: size,
      height: size,
      color: MabuTheme.muted,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
    final peakOpacity = dim ? 0.68 : 1.0;
    if (reduceMotion) return Opacity(opacity: peakOpacity, child: image);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: peakOpacity),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOut,
      builder: (context, value, child) => Opacity(opacity: value, child: child),
      child: image,
    );
  }
}

class _HoldingRing extends StatelessWidget {
  const _HoldingRing({
    required this.size,
    required this.progress,
    required this.accent,
    required this.elapsed,
    required this.best,
    required this.isRecord,
    required this.reduceMotion,
  });

  final double size;
  final double progress;
  final Color accent;
  final Duration elapsed;
  final int best;
  final bool isRecord;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: progress),
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      builder: (context, value, _) => Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [
          // The ring is a labelled value, not an anonymous progress bar.
          Semantics(
            label: best > 0
                ? 'Hold progress against your best'
                : 'First hold progress',
            value: '${(value * 100).round()}%',
            child: ExcludeSemantics(
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 8,
                strokeAlign: CircularProgressIndicator.strokeAlignInside,
                backgroundColor: MabuTheme.surface,
                // Crossfade handled by the enclosing implicit animation, so
                // the colour is exact as soon as the hold turns into a record.
                color: accent,
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: EdgeInsets.all(size * 0.18),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatDuration(elapsed.inSeconds),
                      key: const Key('main-readout'),
                      style: MabuTheme.displayMediumStyle,
                    ),
                    const SizedBox(height: 12),
                    AnimatedOpacity(
                      opacity: isRecord ? 1 : 0,
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: MabuTheme.celadon),
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: Text(
                          'NEW RECORD',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: MabuTheme.celadon,
                            letterSpacing: 2.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      best > 0 ? 'Best ${formatDuration(best)}' : 'First hold',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: MabuTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
