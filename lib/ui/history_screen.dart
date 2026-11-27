import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';
import 'theme.dart';

/// History tab: last-7-days bars on top, holds grouped by day below.
/// Long-press a hold to delete it (with confirmation).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.repo, this.clock});

  final SessionRepository repo;

  /// Injected clock — the "last 7 days" window follows it.
  final DateTime Function()? clock;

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
    return SafeArea(
      child: Column(
        children: [
          // The week chart stays put even with no history at all; only the
          // day groups below it give way to the empty message.
          Padding(
            padding: const EdgeInsets.all(16),
            child: _WeekBars(totals: _totals),
          ),
          const Divider(height: 1),
          Expanded(
            child: _groups.isEmpty
                ? const _EmptyHistory()
                : ListView(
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

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.self_improvement,
              size: 40,
              color: MabuTheme.muted,
            ),
            const SizedBox(height: 12),
            Text(
              'No holds yet. Hold your first mabu!',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: MabuTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.totals});

  final List<DayTotal> totals;

  static const _weekdayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  static const _maxBarHeight = 48.0;
  static const _stubHeight = 2.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxSeconds =
        totals.fold<int>(0, (m, t) => t.seconds > m ? t.seconds : m);
    return Row(
      key: const Key('day-bars'),
      crossAxisAlignment: CrossAxisAlignment.end,
      // A fixed track: zero-height bars are not laid out at all, so every
      // day needs room for its tallest possible bar plus the label.
      children: [
        for (var i = 0; i < totals.length; i++)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pins the column height so a short bar still occupies its
                // slot instead of collapsing the row.
                SizedBox(
                  height: _maxBarHeight,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      key: const Key('day-bar'),
                      height: totals[i].seconds == 0
                          ? _stubHeight
                          // Seconds, never minutes: a 40 s hold must still
                          // draw a bar.
                          : (_maxBarHeight *
                                  totals[i].seconds /
                                  (maxSeconds == 0 ? 1 : maxSeconds))
                              .clamp(4, _maxBarHeight),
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
            '$date - ${formatDuration(total)}',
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
