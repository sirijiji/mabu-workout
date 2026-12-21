import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../content/stance_guide.dart';
import '../data/guide_levels.dart';
import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/guided_session_summary.dart';
import '../models/session.dart';
import '../services/audio_cue_service.dart';
import '../services/wakelock_service.dart';
import 'theme.dart';
import 'timer_screen.dart';

/// Runs one guided level as its prescribed sets. Each set is an ordinary
/// [TimerScreen] save; between sets the screen counts a rest and then starts
/// the next set. A summary closes the session.
class GuidedSessionScreen extends StatefulWidget {
  const GuidedSessionScreen({
    super.key,
    required this.repo,
    required this.level,
    this.wakelock,
    this.clock,
    this.getReady = const Duration(seconds: 5),
    this.audioCues,
    this.audioCuesEnabled = true,
  });

  final SessionRepository repo;
  final StanceLevel level;
  final WakelockService? wakelock;
  final DateTime Function()? clock;
  final Duration getReady;
  final AudioCuePlayer? audioCues;
  final bool audioCuesEnabled;

  @override
  State<GuidedSessionScreen> createState() => _GuidedSessionScreenState();
}

enum _GuidedPhase { starting, rest, summary }

class _GuidedSessionScreenState extends State<GuidedSessionScreen> {
  late final DateTime Function() _now;
  late final AudioCuePlayer _audioCues;
  final List<Session> _sets = [];
  _GuidedPhase _phase = _GuidedPhase.starting;
  DateTime? _restEnd;
  Timer? _restTicker;
  bool _pushingSet = false;
  bool _returning = false;

  @override
  void initState() {
    super.initState();
    _now = widget.clock ?? DateTime.now;
    _audioCues = widget.audioCues ?? AudioCueServiceImpl();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_runSet(1));
    });
  }

  @override
  void dispose() {
    _restTicker?.cancel();
    super.dispose();
  }

  Future<void> _runSet(int number) async {
    if (!mounted || _pushingSet || _returning) return;
    _pushingSet = true;
    final saved = await Navigator.of(context).push<Session>(
      MaterialPageRoute<Session>(
        fullscreenDialog: true,
        builder: (_) => TimerScreen(
          repo: widget.repo,
          clock: widget.clock,
          wakelock: widget.wakelock,
          getReady: widget.getReady,
          guidedLevel: widget.level,
          setNumber: number,
          setCount: widget.level.sessionSets,
          audioCues: widget.audioCues,
          audioCuesEnabled: widget.audioCuesEnabled,
        ),
      ),
    );
    _pushingSet = false;
    if (!mounted || _returning) return;

    if (saved != null) _sets.add(saved);
    if (saved == null || _sets.length >= widget.level.sessionSets) {
      if (_sets.isEmpty) {
        _finish();
      } else {
        _showSummary();
      }
      return;
    }
    _startRest();
  }

  void _startRest() {
    if (!mounted || _returning) return;
    final restSeconds = widget.level.restSeconds;
    if (restSeconds <= 0) {
      unawaited(_runSet(_sets.length + 1));
      return;
    }
    final now = _now();
    setState(() {
      _phase = _GuidedPhase.rest;
      _restEnd = now.add(Duration(seconds: restSeconds));
    });
    _restTicker?.cancel();
    _restTicker = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _tickRest(),
    );
  }

  Duration get _restRemaining {
    final end = _restEnd;
    if (end == null) return Duration.zero;
    final left = end.difference(_now());
    return left.isNegative ? Duration.zero : left;
  }

  void _tickRest() {
    if (!mounted || _phase != _GuidedPhase.rest) return;
    if (_restRemaining <= Duration.zero) {
      _restTicker?.cancel();
      _restTicker = null;
      final next = _sets.length + 1;
      if (next <= widget.level.sessionSets) {
        _playCue(AudioCue.restOver);
        unawaited(_runSet(next));
      } else {
        _showSummary();
      }
      return;
    }
    setState(() {});
  }

  void _playCue(AudioCue cue) {
    if (!widget.audioCuesEnabled) return;
    unawaited(_playCueSafely(cue));
  }

  /// A failed cue is best effort; it must never interrupt rest or the session.
  Future<void> _playCueSafely(AudioCue cue) async {
    try {
      await _audioCues.play(cue);
    } catch (_) {
      // Audio is optional.
    }
  }

  void _skipRest() {
    if (_phase != _GuidedPhase.rest) return;
    _restTicker?.cancel();
    _restTicker = null;
    final next = _sets.length + 1;
    if (next <= widget.level.sessionSets) {
      unawaited(_runSet(next));
    } else {
      _showSummary();
    }
  }

  void _endSession() {
    _restTicker?.cancel();
    _restTicker = null;
    if (_sets.isEmpty) {
      _finish();
    } else {
      _showSummary();
    }
  }

  void _showSummary() {
    if (!mounted || _returning) return;
    _restTicker?.cancel();
    _restTicker = null;
    setState(() => _phase = _GuidedPhase.summary);
  }

  void _finish() {
    if (_returning) return;
    _returning = true;
    _restTicker?.cancel();
    _restTicker = null;
    final summary = _sets.isEmpty
        ? null
        : GuidedSessionSummary(
            level: widget.level,
            sets: List<Session>.unmodifiable(_sets),
          );
    Navigator.of(context).pop(summary);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _returning,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _returning) return;
        if (_phase == _GuidedPhase.rest) {
          _endSession();
        } else {
          _finish();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: switch (_phase) {
            _GuidedPhase.starting => const SizedBox.shrink(),
            _GuidedPhase.rest => _RestView(
              level: widget.level,
              completedSets: _sets.length,
              remaining: _restRemaining,
              restSeconds: widget.level.restSeconds,
              onSkip: _skipRest,
              onEnd: _endSession,
            ),
            _GuidedPhase.summary => _SummaryView(
              level: widget.level,
              sets: _sets,
              onDone: _finish,
            ),
          },
        ),
      ),
    );
  }
}

class _RestView extends StatelessWidget {
  const _RestView({
    required this.level,
    required this.completedSets,
    required this.remaining,
    required this.restSeconds,
    required this.onSkip,
    required this.onEnd,
  });

  final StanceLevel level;
  final int completedSets;
  final Duration remaining;
  final int restSeconds;
  final VoidCallback onSkip;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
    final rawSeconds = (remaining.inMilliseconds / 1000).ceil();
    final remainingSeconds = rawSeconds < 0
        ? 0
        : rawSeconds > restSeconds
        ? restSeconds
        : rawSeconds;
    final progress = restSeconds <= 0
        ? 0.0
        : (remaining.inMilliseconds / (restSeconds * 1000)).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        const padding = 24.0;
        final ringSize = math.min(
          largeText ? 280.0 : 220.0,
          math.max(0.0, constraints.maxWidth - padding * 2),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.all(padding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - padding * 2),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MabuTheme.columnMaxWidth,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: const Text('Rest', style: MabuTheme.headlineStyle),
                    ),
                    const SizedBox(height: 10),
                    Container(width: 28, height: 2, color: MabuTheme.cinnabar),
                    const SizedBox(height: 20),
                    Text(
                      'Set $completedSets of ${level.sessionSets} complete',
                      textAlign: TextAlign.center,
                      style: MabuTheme.bodyLargeStyle.copyWith(
                        color: MabuTheme.text,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: ringSize,
                      height: ringSize,
                      child: Stack(
                        fit: StackFit.expand,
                        alignment: Alignment.center,
                        children: [
                          ExcludeSemantics(
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 8,
                              backgroundColor: MabuTheme.surface,
                              color: MabuTheme.cinnabar,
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
                                      '$remainingSeconds '
                                      '${remainingSeconds == 1 ? 'second' : 'seconds'} of rest',
                                  child: ExcludeSemantics(
                                    child: Text(
                                      formatDuration(remainingSeconds),
                                      key: const Key('rest-readout'),
                                      style: MabuTheme.displayMediumStyle,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Next: Set ${completedSets + 1} of ${level.sessionSets}',
                      textAlign: TextAlign.center,
                      style: MabuTheme.bodyLargeStyle.copyWith(
                        color: MabuTheme.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Breathe, stand naturally, and shake out your legs.',
                      textAlign: TextAlign.center,
                      style: MabuTheme.bodyMediumStyle.copyWith(
                        color: MabuTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        OutlinedButton(
                          onPressed: onSkip,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(140, 52),
                          ),
                          child: const Text('Skip rest'),
                        ),
                        TextButton(
                          onPressed: onEnd,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(140, 52),
                          ),
                          child: const Text('End session'),
                        ),
                      ],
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

class _SummaryView extends StatelessWidget {
  const _SummaryView({
    required this.level,
    required this.sets,
    required this.onDone,
  });

  final StanceLevel level;
  final List<Session> sets;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
    final completed = sets.length;
    final total = sets.fold(0, (sum, set) => sum + set.seconds);
    final best = sets.fold(
      0,
      (best, set) => set.seconds > best ? set.seconds : best,
    );
    final allSets = completed >= level.sessionSets;
    final milestone = milestoneForBest(best);
    final nextLevel = stanceLevelByNumber(milestone.nextLevelNumber);
    final nextText = nextLevel == null || milestone.nextTargetSeconds == null
        ? 'Top level reached'
        : 'Next milestone: Level ${nextLevel.number} · ${nextLevel.name} · '
              '${formatDuration(milestone.nextTargetSeconds!)}';
    final bestColor = best >= level.targetSeconds
        ? MabuTheme.celadon
        : MabuTheme.cinnabar;
    final stats = [
      _SummaryStat(
        label: 'Sets',
        value: '$completed of ${level.sessionSets}',
        valueKey: const Key('summary-sets'),
      ),
      _SummaryStat(
        label: 'Total',
        value: formatDuration(total),
        spokenValue: formatSpokenDuration(total),
        valueKey: const Key('summary-total'),
      ),
      _SummaryStat(
        label: 'Best set',
        value: formatDuration(best),
        spokenValue: formatSpokenDuration(best),
        valueColor: bestColor,
        valueKey: const Key('summary-best'),
      ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: MabuTheme.columnMaxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  allSets ? 'Session complete' : 'Session ended',
                  style: MabuTheme.headlineStyle,
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 28,
                  height: 2,
                  color: MabuTheme.cinnabar,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Level ${level.number} · ${level.name}',
                style: MabuTheme.bodyLargeStyle.copyWith(
                  color: MabuTheme.text,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: MabuTheme.border),
                    bottom: BorderSide(color: MabuTheme.border),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: largeText
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          stats[0],
                          const SizedBox(height: 10),
                          Container(height: 1, color: MabuTheme.border),
                          const SizedBox(height: 10),
                          stats[1],
                          const SizedBox(height: 10),
                          Container(height: 1, color: MabuTheme.border),
                          const SizedBox(height: 10),
                          stats[2],
                        ],
                      )
                    : IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: stats[0]),
                            Container(width: 1, color: MabuTheme.border),
                            Expanded(child: stats[1]),
                            Container(width: 1, color: MabuTheme.border),
                            Expanded(child: stats[2]),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              Text(
                nextText,
                key: const Key('summary-next'),
                style: MabuTheme.bodyMediumStyle.copyWith(
                  color: MabuTheme.muted,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('summary-done'),
                onPressed: onDone,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(64),
                ),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.valueKey,
    this.spokenValue,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? spokenValue;
  final Key valueKey;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$label, ${spokenValue ?? value}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              key: valueKey,
              style: MabuTheme.titleStyle.copyWith(
                color: valueColor ?? MabuTheme.cinnabar,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}
