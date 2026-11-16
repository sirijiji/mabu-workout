import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import 'timer_screen.dart';

/// Train tab: personal best, streak, today's total, and the start button.
/// Stats reload whenever the timer route pops.
class TrainScreen extends StatefulWidget {
  const TrainScreen({super.key, required this.repo});

  final SessionRepository repo;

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
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => TimerScreen(repo: widget.repo),
      ),
    );
    // Savings already notified us; this covers a pop with no save.
    await _loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '馬步',
              style: TextStyle(fontSize: 72, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Hold your horse stance', style: theme.textTheme.bodyLarge),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(child: _StatCard(label: 'Best', value: formatDuration(_best))),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(label: 'Streak', value: '$_streak d')),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(label: 'Today', value: formatDuration(_today))),
              ],
            ),
            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              height: 64,
              child: FilledButton(
                onPressed: _startHold,
                child: const Text(
                  'START HOLD',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: theme.textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
