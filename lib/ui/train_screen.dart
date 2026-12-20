import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';
import '../services/wakelock_service.dart';
import 'seal_mark.dart';
import 'theme.dart';
import 'timer_screen.dart';

/// Train tab: the 馬步 seal, personal best, streak, today's total, and the
/// start action. Stats reload whenever the timer route pops.
class TrainScreen extends StatefulWidget {
  const TrainScreen({super.key, required this.repo, this.clock, this.wakelock});

  final SessionRepository repo;

  /// Injected clock, tests move "today" and hold time without waiting.
  final DateTime Function()? clock;

  /// Injected wakelock, handed to the timer route.
  final WakelockService? wakelock;

  @override
  State<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends State<TrainScreen> {
  int _best = 0;
  int _today = 0;
  int _streak = 0;

  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_loadStats);
    _loadStats();
  }

  @override
  void dispose() {
    widget.repo.removeListener(_loadStats);
    super.dispose();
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
    });
  }

  Future<void> _startHold() async {
    final saved = await Navigator.of(context).push<Session>(
      MaterialPageRoute<Session>(
        fullscreenDialog: true,
        builder: (_) => TimerScreen(
          repo: widget.repo,
          clock: widget.clock,
          wakelock: widget.wakelock,
        ),
      ),
    );
    if (!mounted) return;
    if (saved != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: MabuTheme.celadon,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text('Saved ${formatDuration(saved.seconds)} hold'),
            ],
          ),
        ),
      );
    }
    // Savings already notified us; this covers a pop with no save.
    await _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          const padding = 24.0;
          final compact = constraints.maxHeight < 560;
          // In a short window the seal would push the ledger below the fold,
          // at every text scale. It yields so the numbers and the action both
          // stay on the first paint.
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
            const SizedBox(height: 28),
            _LedgerBand(best: _best, streak: _streak, today: _today),
          ];
          final cta = _SealCta(onPressed: _startHold);

          // A short window at a large font scale cannot hold both the practice
          // and the action. Pin START HOLD to the bottom and let the practice
          // scroll above it; taller windows keep the centred column.
          if (compact) {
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

          // The practice is centred, and a 2.0 text scale on a tall phone
          // scrolls as a whole instead of clipping the START HOLD button.
          return SingleChildScrollView(
            padding: const EdgeInsets.all(padding),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - padding * 2),
              ),
              child: IntrinsicHeight(
                child: Center(
                  child: ConstrainedBox(
                    // Tablets get a readable column, not a stretched phone.
                    constraints: const BoxConstraints(
                      maxWidth: MabuTheme.columnMaxWidth,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [...practice, const SizedBox(height: 48), cta],
                    ),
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
    return Container(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: MabuTheme.border),
          bottom: BorderSide(color: MabuTheme.border),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14),
      // IntrinsicHeight lets the rules stretch to the full stat block, so a
      // large text scale cannot leave short floating stubs between columns.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _LedgerStat(
                key: const Key('stat-Best'),
                label: 'Best',
                value: formatDuration(best),
              ),
            ),
            const _LedgerRule(),
            Expanded(
              child: _LedgerStat(
                key: const Key('stat-Streak'),
                label: 'Streak',
                value: streak == 1 ? '1 day' : '$streak days',
                valueColor: streak > 0 ? MabuTheme.celadon : null,
              ),
            ),
            const _LedgerRule(),
            Expanded(
              child: _LedgerStat(
                key: const Key('stat-Today'),
                label: 'Today',
                value: formatDuration(today),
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
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // A large font scale cannot widen three columns, so the numeral
          // shrinks to the column rather than overflowing it.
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
