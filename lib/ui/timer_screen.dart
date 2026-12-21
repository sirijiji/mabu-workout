import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../content/stance_guide.dart';
import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';
import '../services/audio_cue_service.dart';
import '../services/wakelock_service.dart';
import 'error_notice.dart';
import 'theme.dart';

/// Full-screen free-hold timer.
///
/// 5 s "get into your 馬步" countdown, then a drift-free count-up: elapsed is
/// always `clock() - holdStart`, never accumulated from ticks. The ring fills
/// against the personal best and turns green with "NEW RECORD" once the hold
/// passes it. Done freezes the duration first and then asks "Hold 1m 23s.
/// Save?". Every displayed duration carries its unit.
class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.repo,
    this.wakelock,
    this.clock,
    this.getReady = const Duration(seconds: 5),
    this.guidedLevel,
    this.setNumber = 1,
    this.setCount,
    this.audioCues,
    this.audioCuesEnabled = true,
  });

  final SessionRepository repo;

  /// Null → [WakelockServiceImpl]. Failures never interrupt a hold.
  final WakelockService? wakelock;

  /// Null → [DateTime.now]. Tests inject a clock they advance explicitly.
  final DateTime Function()? clock;

  final Duration getReady;

  /// When set, the ring fills toward this level's target and the stamp says
  /// TARGET, while free mode keeps the personal-best ring and NEW RECORD.
  final StanceLevel? guidedLevel;

  /// One-based set number within a guided session.
  final int setNumber;

  /// Total sets in the session. Null uses the level's own session size.
  final int? setCount;

  /// Injectable cue player; null uses the bundled SoundPool channel.
  final AudioCuePlayer? audioCues;

  /// The persisted Settings choice read when this hold starts.
  final bool audioCuesEnabled;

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
  late final AudioCuePlayer _audioCues;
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
  Session? _savedSession;
  int _best = 0;

  int get _setCount => widget.setCount ?? widget.guidedLevel?.sessionSets ?? 1;

  /// The record cue fires once per hold, the first time the count passes the
  /// best. Without the latch every tick past the best would buzz.
  bool _recordCueSent = false;
  bool _halfwayCueSent = false;
  bool _tenSecondsCueSent = false;

  Timer? _tickTimer;

  /// The duration being decided. Done on the very first frame (elapsed 0)
  /// still counts as a hold — sub-second taps clamp to one second.
  Duration get _held => _frozenAt?.difference(_holdStart) ?? _elapsed;

  @override
  void initState() {
    super.initState();
    _wakelock = widget.wakelock ?? WakelockServiceImpl();
    _audioCues = widget.audioCues ?? AudioCueServiceImpl();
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
      _playCue(AudioCue.hold);
      _startHoldTicks();
    }
    final seconds = _elapsed.inSeconds;
    final guidedTarget = widget.guidedLevel?.targetSeconds;

    // Thresholds are evaluated from the clock, never accumulated, and each
    // latch closes once. If a jump crosses several thresholds, the most
    // important cue wins so two voices never overlap.
    final halfwayAt = guidedTarget != null
        ? (guidedTarget + 1) ~/ 2
        : (_best > 0 ? (_best + 1) ~/ 2 : null);
    final tenAt = guidedTarget != null
        ? (guidedTarget > 10 ? guidedTarget - 10 : null)
        : (_best > 10 ? _best - 10 : null);
    final halfwayDue =
        !_halfwayCueSent && halfwayAt != null && seconds >= halfwayAt;
    final tenDue = !_tenSecondsCueSent && tenAt != null && seconds >= tenAt;
    if (halfwayDue) _halfwayCueSent = true;
    if (tenDue) _tenSecondsCueSent = true;

    AudioCue? cue;
    if (!_recordCueSent) {
      if (guidedTarget != null && seconds >= guidedTarget) {
        _recordCueSent = true;
        unawaited(HapticFeedback.mediumImpact());
        cue = AudioCue.targetReached;
      } else if (guidedTarget == null && seconds > _best) {
        // A tie is not a record, so the count must strictly pass the best.
        _recordCueSent = true;
        unawaited(HapticFeedback.mediumImpact());
        cue = AudioCue.newRecord;
      }
    }
    if (cue == null) {
      if (tenDue) {
        cue = AudioCue.tenSeconds;
      } else if (halfwayDue) {
        cue = AudioCue.halfway;
      }
    }
    if (cue != null) _playCue(cue);
  }

  void _playCue(AudioCue cue) {
    if (!widget.audioCuesEnabled) return;
    unawaited(_playCueSafely(cue));
  }

  /// A failed cue is best effort; it must never interrupt the hold.
  Future<void> _playCueSafely(AudioCue cue) async {
    try {
      await _audioCues.play(cue);
    } catch (_) {
      // Audio is optional.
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

  Future<bool> _save(Duration held) async {
    try {
      final saved = await widget.repo.insert(
        seconds: math.max(1, held.inSeconds),
        startedAt: _holdStart,
      );
      if (mounted) _savedSession = saved;
      return true;
    } catch (_) {
      return false;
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
      builder: (ctx) => _SaveHoldDialog(held: held, onSave: () => _save(held)),
    );
    if (!mounted) return;
    _dialogOpen = false;
    if (choice == true) {
      final saved = _savedSession;
      _savedSession = null;
      _popScreen(saved);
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
                  guidedLevel: widget.guidedLevel,
                  setNumber: widget.setNumber,
                  setCount: _setCount,
                  reduceMotion: reduceMotion,
                  onDone: _confirmDone,
                  onGiveUp: _confirmGiveUp,
                )
              : _CountdownView(
                  remaining: _countdownValue(),
                  total: widget.getReady,
                  guidedLevel: widget.guidedLevel,
                  setNumber: widget.setNumber,
                  setCount: _setCount,
                  reduceMotion: reduceMotion,
                  onCancel: _popScreen,
                ),
        ),
      ),
    );
  }
}

/// Save dialog that keeps a failed save in place, with the frozen duration,
/// until the user retries, discards, or backs out.
class _SaveHoldDialog extends StatefulWidget {
  const _SaveHoldDialog({required this.held, required this.onSave});

  final Duration held;
  final Future<bool> Function() onSave;

  @override
  State<_SaveHoldDialog> createState() => _SaveHoldDialogState();
}

class _SaveHoldDialogState extends State<_SaveHoldDialog> {
  static const _saveError = "Couldn't save this hold. Try again.";

  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.onSave();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = false;
      _error = _saveError;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: const Text('Save hold'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Hold ${formatDuration(widget.held.inSeconds)}. Save?'),
            if (_error != null) ...[
              const SizedBox(height: 16),
              ErrorNotice(message: _error!),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(false),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 8),
                      Text('Saving'),
                    ],
                  )
                : const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _CountdownView extends StatelessWidget {
  const _CountdownView({
    required this.remaining,
    required this.total,
    required this.guidedLevel,
    required this.setNumber,
    required this.setCount,
    required this.reduceMotion,
    required this.onCancel,
  });

  final int remaining;
  final Duration total;
  final StanceLevel? guidedLevel;
  final int setNumber;
  final int setCount;
  final bool reduceMotion;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = 24.0;
        const cueSize = 72.0;
        final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
        // On a short window the countdown keeps its ring and Cancel only; the
        // pose cue yields rather than pushing them into a scroll.
        final showCue = constraints.maxHeight >= 520;
        final ringSize = math.min(
          largeText ? 320.0 : 220.0,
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
                              padding: EdgeInsets.all(
                                ringSize * (largeText ? 0.10 : 0.18),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Semantics(
                                  liveRegion: true,
                                  label:
                                      '$remaining ${remaining == 1 ? 'second' : 'seconds'}',
                                  child: ExcludeSemantics(
                                    child: Text(
                                      formatDuration(remaining),
                                      // Same key as the hold readout: "the big
                                      // number" is one widget across both phases.
                                      key: const Key('main-readout'),
                                      style: MabuTheme.displayStyle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                    if (guidedLevel != null) ...[
                      if (setCount > 1) ...[
                        Text(
                          'Set $setNumber of $setCount',
                          key: const Key('guided-set'),
                          textAlign: TextAlign.center,
                          style: MabuTheme.bodyLargeStyle.copyWith(
                            color: MabuTheme.text,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text(
                        'Level ${guidedLevel!.number} · target '
                        '${formatDuration(guidedLevel!.targetSeconds)}',
                        key: const Key('guided-target'),
                        textAlign: TextAlign.center,
                        style: MabuTheme.bodyMediumStyle.copyWith(
                          color: MabuTheme.muted,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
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
    required this.guidedLevel,
    required this.setNumber,
    required this.setCount,
    required this.reduceMotion,
    required this.onDone,
    required this.onGiveUp,
  });

  final Duration elapsed;
  final int best;
  final StanceLevel? guidedLevel;
  final int setNumber;
  final int setCount;
  final bool reduceMotion;
  final VoidCallback onDone;
  final VoidCallback onGiveUp;

  int get _seconds => elapsed.inSeconds;

  /// Past the personal best strictly - a tie is not a record.
  bool get _isRecord => _seconds > best;

  bool get _targetReached =>
      guidedLevel != null && _seconds >= guidedLevel!.targetSeconds;

  /// In guided mode celadon is earned by reaching the level target; in free
  /// mode it stays earned by passing the personal best.
  bool get _earned => guidedLevel != null ? _targetReached : _isRecord;

  /// No best yet → the hold itself is the measure: the ring fills every
  /// [firstRecordTarget] seconds until a record exists.
  static const firstRecordTarget = 60;

  double get _progress {
    final target = guidedLevel?.targetSeconds;
    if (target != null) {
      return (elapsed.inMilliseconds / (target * 1000)).clamp(0, 1);
    }
    if (best > 0) return (elapsed.inMilliseconds / (best * 1000)).clamp(0, 1);
    return (elapsed.inMilliseconds / (firstRecordTarget * 1000)).clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final accent = _earned ? MabuTheme.celadon : MabuTheme.cinnabar;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
    final maxRing = largeText ? 340.0 : 280.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          children: [
            if (guidedLevel != null && setCount > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: Text(
                  'Set $setNumber of $setCount',
                  key: const Key('guided-set'),
                  textAlign: TextAlign.center,
                  style: MabuTheme.bodyLargeStyle.copyWith(
                    color: MabuTheme.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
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
                      maxRing,
                      math.min(width, height - stanceSize - stackedGap),
                    );
                  } else if (sideBySide) {
                    ringSize = math.min(
                      maxRing,
                      math.min(height, width - stanceSize - sideGap),
                    );
                  } else {
                    ringSize = math.min(maxRing, math.min(width, height));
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
                      isRecord: _earned,
                      guidedLevel: guidedLevel,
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
    required this.guidedLevel,
    required this.reduceMotion,
  });

  final double size;
  final double progress;
  final Color accent;
  final Duration elapsed;
  final int best;

  /// True when the hold has earned celadon: a new record in free mode, or the
  /// level target in guided mode.
  final bool isRecord;
  final StanceLevel? guidedLevel;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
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
          // Static while the hold runs, so it announces the start once and
          // speaks again only when the earned state changes.
          Semantics(
            liveRegion: true,
            container: true,
            label: guidedLevel != null
                ? (isRecord ? 'Target reached' : 'Hold started')
                : (isRecord ? 'New record' : 'Hold started'),
            child: const SizedBox(width: 1, height: 1),
          ),
          // The ring is a labelled value, not an anonymous progress bar.
          Semantics(
            label: guidedLevel != null
                ? 'Level ${guidedLevel!.number} target progress'
                : best > 0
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
              padding: EdgeInsets.all(size * (largeText ? 0.08 : 0.18)),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      label: formatSpokenDuration(elapsed.inSeconds),
                      excludeSemantics: true,
                      child: Text(
                        formatDuration(elapsed.inSeconds),
                        key: const Key('main-readout'),
                        style: MabuTheme.displayMediumStyle,
                      ),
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
                          guidedLevel != null ? 'TARGET' : 'NEW RECORD',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: MabuTheme.celadon,
                            letterSpacing: 2.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (guidedLevel != null)
                      Text(
                        'Level ${guidedLevel!.number} · target '
                        '${formatDuration(guidedLevel!.targetSeconds)}',
                        key: const Key('guided-target'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: MabuTheme.muted,
                        ),
                      )
                    else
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
            ),
          ),
        ],
      ),
    );
  }
}
