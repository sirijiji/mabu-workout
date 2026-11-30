import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';
import '../services/wakelock_service.dart';
import 'theme.dart';
import 'timer_screen.dart';

/// Train tab: personal best, streak, today's total, and the start button.
/// Stats reload whenever the timer route pops.
class TrainScreen extends StatefulWidget {
  const TrainScreen({super.key, required this.repo, this.clock, this.wakelock});

  final SessionRepository repo;

  /// Injected clock — tests move "today" and hold time without waiting.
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
                color: MabuTheme.success,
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
          // In a short window at a large text scale the decorative mark would
          // push the stat row into a clipped scroll. It yields so the numbers
          // and the action both stay on the first paint.
          final showMark =
              !compact || MediaQuery.textScalerOf(context).scale(1) <= 1.3;
          final practice = <Widget>[
            if (showMark) ...[
              const Text('馬步', style: MabuTheme.markStyle),
              const SizedBox(height: 8),
            ],
            Text(
              'Hold your horse stance',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: _StatCard(label: 'Best', value: formatDuration(_best)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Streak',
                    value: _streak == 1 ? '1 day' : '$_streak days',
                    valueColor: _streak > 0 ? MabuTheme.success : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    label: 'Today',
                    value: formatDuration(_today),
                  ),
                ),
              ],
            ),
          ];
          final cta = Container(
            width: double.infinity,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [MabuTheme.primary, MabuTheme.emberDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(32),
              boxShadow: [
                BoxShadow(
                  color: MabuTheme.primary.withValues(alpha: 0.35),
                  blurRadius: 28,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: FilledButton(
              onPressed: _startHold,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: MabuTheme.onPrimary,
              ),
              child: const Text('START HOLD', style: MabuTheme.actionStyle),
            ),
          );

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

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, this.valueColor});

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: Key('stat-$label'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            // A large font scale cannot widen three cards, so the numeral
            // shrinks to the card rather than overflowing it.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: MabuTheme.titleStyle.copyWith(
                  color: valueColor ?? theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
