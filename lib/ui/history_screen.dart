import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';

/// History tab: last-7-days bars on top, holds grouped by day below.
/// Long-press a hold to delete it (with confirmation).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.repo});

  final SessionRepository repo;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<DayTotal> _totals = const [];
  Map<String, List<Session>> _groups = const {};

  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    widget.repo.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.repo.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final totals = await widget.repo.lastNDayTotals(7);
    final groups = await widget.repo.groupedByDay();
    if (!mounted) return;
    setState(() {
      _totals = totals;
      _groups = groups;
      _loaded = true;
    });
  }

  Future<void> _confirmDelete(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text('Delete this hold?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.repo.delete(id);
    // The repository notifies listeners, which reloads this screen.
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_groups.isEmpty) {
      return const Center(
        child: Text('No holds yet. Hold your first mabu!'),
      );
    }
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _WeekBars(totals: _totals),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              children: [
                for (final entry in _groups.entries)
                  _DayGroup(
                    date: entry.key,
                    sessions: entry.value,
                    onLongPress: (id) => _confirmDelete(id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.totals});

  final List<DayTotal> totals;

  static const _weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxSeconds =
        totals.fold<int>(0, (m, t) => t.seconds > m ? t.seconds : m);
    return Row(
      key: const Key('day-bars'),
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < totals.length; i++)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: totals[i].seconds == 0
                      ? 2
                      : (48 * totals[i].seconds / (maxSeconds == 0 ? 1 : maxSeconds))
                          .clamp(4, 48),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: totals[i].seconds == 0
                        ? theme.colorScheme.outlineVariant
                        : theme.colorScheme.primary,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _weekdayInitials[
                      DateTime.parse(totals[i].date).weekday - 1],
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.date,
    required this.sessions,
    required this.onLongPress,
  });

  final String date;
  final List<Session> sessions;
  final void Function(int id) onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = sessions.fold<int>(0, (sum, s) => sum + s.seconds);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            '$date · ${formatDuration(total)}',
            style: theme.textTheme.titleSmall,
          ),
        ),
        for (final s in sessions)
          ListTile(
            dense: true,
            leading: const Icon(Icons.self_improvement),
            title: Text(formatDuration(s.seconds)),
            onLongPress: () => onLongPress(s.id!),
          ),
      ],
    );
  }
}
