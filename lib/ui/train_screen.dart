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
import '../services/settings_controller.dart';
import '../services/training_mode_controller.dart';
import '../services/wakelock_service.dart';
import 'guided_session_screen.dart';
import 'seal_mark.dart';
import 'theme.dart';
import 'timer_screen.dart';

/// Train tab: the 馬步 seal, personal best, streak, today's total, and the
/// start action. Stats reload whenever the timer route pops.
class TrainScreen extends StatefulWidget {
  const TrainScreen({
    super.key,
    required this.repo,
    this.clock,
    this.wakelock,
    this.trainingMode,
    this.settings,
    this.audioCues,
  });

  final SessionRepository repo;

  /// Injected clock, tests move "today" and hold time without waiting.
  final DateTime Function()? clock;

  /// Injected wakelock, handed to the timer route.
  final WakelockService? wakelock;

  /// Persisted first-page mode; tests can inject an in-memory controller.
  final TrainingModeController? trainingMode;

  /// Reads the persisted Audio cues choice when a hold starts.
  final SettingsController? settings;

  /// Injectable cue player; tests record cues without the platform channel.
  final AudioCuePlayer? audioCues;

  @override
  State<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends State<TrainScreen> {
  int _best = 0;
  int _today = 0;
  int _streak = 0;
  bool _loaded = false;
  late final TrainingModeController _trainingMode;
  late final bool _ownsTrainingMode;

  @override
  void initState() {
    super.initState();
    _ownsTrainingMode = widget.trainingMode == null;
    _trainingMode = widget.trainingMode ?? TrainingModeController();
    _trainingMode.addListener(_onModeChanged);
    widget.repo.addListener(_loadStats);
    _loadStats();
  }

  @override
  void dispose() {
    _trainingMode.removeListener(_onModeChanged);
    if (_ownsTrainingMode) _trainingMode.dispose();
    widget.repo.removeListener(_loadStats);
    super.dispose();
  }

  void _onModeChanged() {
    if (mounted) setState(() {});
  }

  void _selectFree() {
    unawaited(_trainingMode.setFree());
  }

  Future<void> _selectGuidedLevel() async {
    final suggested = milestoneForBest(_best).levelNumber;
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: MabuTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
      ),
      builder: (ctx) => _LevelChooserSheet(
        suggestedLevelNumber: suggested,
        selectedLevelNumber: _trainingMode.guidedLevel,
      ),
    );
    if (picked == null) return;
    await _trainingMode.setGuidedLevel(picked);
  }

  Future<void> _loadStats() async {
    final best = await widget.repo.bestSeconds();
    final today = await widget.repo.todaySeconds();
    final streak = await widget.repo.streakDays();
    if (!mounted) return;
    setState(() {
      _best = best;
      _today = today;
      _streak = streak;
      _loaded = true;
    });
  }

  Future<void> _startHold() async {
    final guidedLevel = _trainingMode.isGuided
        ? stanceLevelByNumber(_trainingMode.guidedLevel)
        : null;
    final audioCuesEnabled = widget.settings?.audioCuesEnabled ?? true;
    if (guidedLevel != null) {
      final summary = await Navigator.of(context).push<GuidedSessionSummary>(
        MaterialPageRoute<GuidedSessionSummary>(
          fullscreenDialog: true,
          builder: (_) => GuidedSessionScreen(
            repo: widget.repo,
            level: guidedLevel,
            clock: widget.clock,
            wakelock: widget.wakelock,
            audioCues: widget.audioCues,
            audioCuesEnabled: audioCuesEnabled,
          ),
        ),
      );
      if (!mounted) return;
      if (summary != null && summary.completedSets > 0) {
        final sets = summary.completedSets;
        _showSaved(
          'Saved $sets ${sets == 1 ? 'set' : 'sets'} · '
          '${formatDuration(summary.totalSeconds)} total',
        );
      }
      await _loadStats();
      return;
    }
    final saved = await Navigator.of(context).push<Session>(
      MaterialPageRoute<Session>(
        fullscreenDialog: true,
        builder: (_) => TimerScreen(
          repo: widget.repo,
          clock: widget.clock,
          wakelock: widget.wakelock,
          audioCues: widget.audioCues,
          audioCuesEnabled: audioCuesEnabled,
        ),
      ),
    );
    if (!mounted) return;
    if (saved != null) {
      _showSaved('Saved ${formatDuration(saved.seconds)} hold');
    }
    // Savings already notified us; this covers a pop with no save.
    await _loadStats();
  }

  void _showSaved(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: MabuTheme.celadon, size: 20),
            const SizedBox(width: 10),
            Flexible(child: Text(message)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const padding = 24.0;
          final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
          final compact = constraints.maxHeight < 560;
          final guidedLevel = _trainingMode.isGuided
              ? stanceLevelByNumber(_trainingMode.guidedLevel)
              : null;
          // A short window hides the seal so the ledger and action both stay
          // on the first paint. Large text or a short guided layout pins the
          // action at the bottom, so START HOLD never drops below the fold.
          final pinCta =
              compact ||
              largeText ||
              (guidedLevel != null && constraints.maxHeight < 620);
          final showMark = !compact;
          final practice = <Widget>[
            if (showMark) ...[
              const SealMark(size: 148),
              const SizedBox(height: 20),
            ],
            Text(
              'Hold your horse stance',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: MabuTheme.muted,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 22),
            _loaded
                ? _LedgerBand(best: _best, streak: _streak, today: _today)
                : const _LedgerSkeleton(),
            const SizedBox(height: 18),
            _TrainingModeSelector(
              mode: _trainingMode.mode,
              onFree: _selectFree,
              onGuided: _selectGuidedLevel,
            ),
            if (guidedLevel != null) ...[
              const SizedBox(height: 6),
              _GuidedLevelSummary(
                level: guidedLevel,
                onChange: _selectGuidedLevel,
              ),
            ],
          ];
          final cta = _SealCta(onPressed: _startHold);

          // Short or large-text windows pin START HOLD below the scrolling
          // practice; taller windows keep the centred column.
          if (pinCta) {
            return Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, scroll) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        padding,
                        padding,
                        padding,
                        0,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(0, scroll.maxHeight - padding),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: MabuTheme.columnMaxWidth,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: practice,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    padding,
                    16,
                    padding,
                    padding,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: MabuTheme.columnMaxWidth,
                      ),
                      child: cta,
                    ),
                  ),
                ),
              ],
            );
          }

          // The practice is centred; when it outgrows the window the whole
          // page scrolls instead of clipping the START HOLD button.
          return SingleChildScrollView(
            padding: const EdgeInsets.all(padding),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - padding * 2),
              ),
              child: Center(
                child: ConstrainedBox(
                  // Tablets get a readable column, not a stretched phone.
                  constraints: const BoxConstraints(
                    maxWidth: MabuTheme.columnMaxWidth,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [...practice, const SizedBox(height: 24), cta],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Quiet ruled tabs below the ledger, grouped with the action. The selected
/// side uses a cinnabar underline, never a filled surface; START HOLD remains
/// the only filled cinnabar action on the screen.
class _TrainingModeSelector extends StatelessWidget {
  const _TrainingModeSelector({
    required this.mode,
    required this.onFree,
    required this.onGuided,
  });

  final TrainingMode mode;
  final VoidCallback onFree;
  final VoidCallback onGuided;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Training mode',
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: MabuTheme.border)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ModeSegment(
                  label: 'Free hold',
                  selected: mode == TrainingMode.free,
                  onTap: onFree,
                ),
              ),
              Expanded(
                child: _ModeSegment(
                  label: 'Level guidance',
                  selected: mode == TrainingMode.guided,
                  onTap: onGuided,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: MabuTheme.sans,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: 0.4,
                      color: selected ? MabuTheme.text : MabuTheme.muted,
                    ),
                  ),
                ),
                if (selected)
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SizedBox(
                      height: 2,
                      child: ColoredBox(color: MabuTheme.cinnabar),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuidedLevelSummary extends StatelessWidget {
  const _GuidedLevelSummary({required this.level, required this.onChange});

  final StanceLevel level;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Level ${level.number} · ${level.name}',
          style: MabuTheme.bodyLargeStyle.copyWith(
            color: MabuTheme.text,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          level.target,
          style: MabuTheme.bodyMediumStyle.copyWith(color: MabuTheme.muted),
        ),
      ],
    );
    final change = TextButton(
      onPressed: onChange,
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: const Text('Change level'),
    );
    return Container(
      key: const Key('guided-level-summary'),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                details,
                Align(alignment: Alignment.centerLeft, child: change),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: details),
                const SizedBox(width: 8),
                change,
              ],
            ),
    );
  }
}

class _LevelChooserSheet extends StatelessWidget {
  const _LevelChooserSheet({
    required this.suggestedLevelNumber,
    required this.selectedLevelNumber,
  });

  final int suggestedLevelNumber;
  final int? selectedLevelNumber;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.8;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: const Text(
                        'Choose a level',
                        style: TextStyle(
                          fontFamily: MabuTheme.serif,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: MabuTheme.text,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose a level for target guidance on Train. You can '
                      'change it anytime.',
                      style: MabuTheme.bodyMediumStyle.copyWith(
                        color: MabuTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              for (final level in stanceLevels)
                _LevelChoiceRow(
                  level: level,
                  suggested: level.number == suggestedLevelNumber,
                  selected: level.number == selectedLevelNumber,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelChoiceRow extends StatelessWidget {
  const _LevelChoiceRow({
    required this.level,
    required this.suggested,
    required this.selected,
  });

  final StanceLevel level;
  final bool suggested;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final badge = selected
        ? 'Selected'
        : suggested
        ? 'Suggested by your best'
        : null;
    final badgeColor = selected ? MabuTheme.text : MabuTheme.muted;
    void choose() => Navigator.of(context).pop(level.number);
    return Semantics(
      key: Key('level-choice-${level.number}'),
      container: true,
      button: true,
      selected: selected,
      label: 'Level ${level.number}, ${level.name}, ${level.target}',
      onTap: choose,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: choose,
          child: Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: MabuTheme.border)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Level ${level.number}',
                      style: MabuTheme.bodyMediumStyle.copyWith(
                        color: MabuTheme.actionText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (badge != null)
                      Text(
                        badge,
                        style: MabuTheme.bodyMediumStyle.copyWith(
                          color: badgeColor,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  level.name,
                  style: const TextStyle(
                    fontFamily: MabuTheme.serif,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: MabuTheme.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  level.target,
                  style: MabuTheme.bodyMediumStyle.copyWith(
                    color: MabuTheme.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  level.horizon,
                  style: MabuTheme.bodyMediumStyle.copyWith(
                    color: MabuTheme.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Three ruled stat columns, not three cards: the ledger is part of the page.
class _LedgerBand extends StatelessWidget {
  const _LedgerBand({
    required this.best,
    required this.streak,
    required this.today,
  });

  final int best;
  final int streak;
  final int today;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.0;
    const decoration = BoxDecoration(
      border: Border(
        top: BorderSide(color: MabuTheme.border),
        bottom: BorderSide(color: MabuTheme.border),
      ),
    );
    final streakValue = streak == 1 ? '1 day' : '$streak days';
    final streakColor = streak > 0 ? MabuTheme.celadon : null;
    // Any enlarged text reflows into three ruled rows, so the stats keep the
    // full system text size instead of shrinking inside fixed columns.
    if (largeText) {
      return Container(
        decoration: decoration,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            _LedgerRow(
              key: const Key('stat-Best'),
              label: 'Best',
              value: formatDuration(best),
              spokenValue: formatSpokenDuration(best),
            ),
            const _LedgerHRule(),
            _LedgerRow(
              key: const Key('stat-Streak'),
              label: 'Streak',
              value: streakValue,
              valueColor: streakColor,
            ),
            const _LedgerHRule(),
            _LedgerRow(
              key: const Key('stat-Today'),
              label: 'Today',
              value: formatDuration(today),
              spokenValue: formatSpokenDuration(today),
            ),
          ],
        ),
      );
    }
    return Container(
      decoration: decoration,
      padding: const EdgeInsets.symmetric(vertical: 14),
      // IntrinsicHeight lets the rules stretch to the full stat block.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _LedgerStat(
                key: const Key('stat-Best'),
                label: 'Best',
                value: formatDuration(best),
                spokenValue: formatSpokenDuration(best),
              ),
            ),
            const _LedgerRule(),
            Expanded(
              child: _LedgerStat(
                key: const Key('stat-Streak'),
                label: 'Streak',
                value: streakValue,
                valueColor: streakColor,
              ),
            ),
            const _LedgerRule(),
            Expanded(
              child: _LedgerStat(
                key: const Key('stat-Today'),
                label: 'Today',
                value: formatDuration(today),
                spokenValue: formatSpokenDuration(today),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedgerStat extends StatelessWidget {
  const _LedgerStat({
    super.key,
    required this.label,
    required this.value,
    this.spokenValue,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? spokenValue;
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
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: MabuTheme.titleStyle.copyWith(
                  color: valueColor ?? MabuTheme.cinnabar,
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label.toUpperCase(),
                maxLines: 1,
                style: MabuTheme.labelStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Large-text ledger row: the value keeps its full scaled size above its label.
class _LedgerRow extends StatelessWidget {
  const _LedgerRow({
    super.key,
    required this.label,
    required this.value,
    this.spokenValue,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? spokenValue;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$label, ${spokenValue ?? value}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: MabuTheme.titleStyle.copyWith(
                color: valueColor ?? MabuTheme.cinnabar,
              ),
            ),
            const SizedBox(height: 4),
            Text(label.toUpperCase(), style: MabuTheme.labelStyle),
          ],
        ),
      ),
    );
  }
}

class _LedgerHRule extends StatelessWidget {
  const _LedgerHRule();

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: MabuTheme.border);
}

/// Reserves the ledger's room while the first stats query runs instead of
/// flashing a false 0s / 0 days.
class _LedgerSkeleton extends StatelessWidget {
  const _LedgerSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const Key('stats-loading'),
      container: true,
      label: 'Loading your stats',
      child: ExcludeSemantics(
        child: Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: MabuTheme.border),
              bottom: BorderSide(color: MabuTheme.border),
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const _LedgerRule(),
                  const Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 48,
                          height: 24,
                          child: ColoredBox(color: MabuTheme.surface),
                        ),
                        SizedBox(height: 8),
                        SizedBox(
                          width: 36,
                          height: 14,
                          child: ColoredBox(color: MabuTheme.surface),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LedgerRule extends StatelessWidget {
  const _LedgerRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('ledger-rule'),
      width: 1,
      color: MabuTheme.border,
    );
  }
}

/// The only filled cinnabar surface on the screen: a stamp, not a glow.
class _SealCta extends StatefulWidget {
  const _SealCta({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_SealCta> createState() => _SealCtaState();
}

class _SealCtaState extends State<_SealCta> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: double.infinity,
          height: 64,
          decoration: BoxDecoration(
            color: MabuTheme.cinnabar,
            borderRadius: BorderRadius.circular(8),
          ),
          child: FilledButton(
            onPressed: widget.onPressed,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: MabuTheme.ink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('START HOLD', style: MabuTheme.actionStyle),
          ),
        ),
      ),
    );
  }
}
