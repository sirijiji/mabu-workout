import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';
import 'seal_mark.dart';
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
    // Flatten days and holds into one row list so the list can build only
    // what is on screen, however long the history grows.
    final rows = <_HistoryRow>[
      for (final entry in _groups.entries) ...[
        _DayHeaderRow(
          date: entry.key,
          total: entry.value.fold<int>(0, (sum, s) => sum + s.seconds),
        ),
        for (final session in entry.value) _SessionRow(session),
      ],
    ];
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: MabuTheme.contentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: const Text(
                        'History',
                        style: MabuTheme.headlineStyle,
                      ),
                    ),
                    // A cinnabar tally rule under the heading: the page is
                    // ruled, not carded.
                    const SizedBox(height: 10),
                    Container(width: 28, height: 2, color: MabuTheme.cinnabar),
                  ],
                ),
              ),
              // The week chart stays put even with no history at all; only
              // the day groups below it give way to the empty message.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: MabuTheme.columnMaxWidth,
                    ),
                    child: _WeekBars(totals: _totals),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: rows.isEmpty
                    ? const _EmptyHistory()
                    : ListView.builder(
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final row = rows[index];
                          return switch (row) {
                            _DayHeaderRow() => _DayHeader(
                              date: row.date,
                              total: row.total,
                            ),
                            _SessionRow() => _SessionTile(
                              session: row.session,
                              onDelete: () => _confirmDelete(row.session.id!),
                            ),
                          };
                        },
                      ),
              ),
            ],
          ),
        ),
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
            const SealMark(size: 84, color: MabuTheme.muted),
            const SizedBox(height: 20),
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
  static const _weekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _maxBarHeight = 48.0;
  static const _stubHeight = 2.0;

  /// What TalkBack reads for one bar: the full weekday and the day total,
  /// because the single-letter initial and the bar height carry nothing
  /// spoken.
  String _dayLabel(DayTotal total) {
    final weekday = _weekdayNames[DateTime.parse(total.date).weekday - 1];
    return total.seconds == 0
        ? '$weekday, no holds'
        : '$weekday, ${_spokenDuration(total.seconds)}';
  }

  static String _spokenDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final rest = seconds % 60;
    final parts = <String>[
      if (minutes > 0) '$minutes ${minutes == 1 ? 'minute' : 'minutes'}',
      if (rest > 0) '$rest ${rest == 1 ? 'second' : 'seconds'}',
    ];
    return parts.isEmpty ? '0 seconds' : parts.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxSeconds = totals.fold<int>(
      0,
      (m, t) => t.seconds > m ? t.seconds : m,
    );
    return Semantics(
      label: 'Last 7 days',
      container: true,
      child: Row(
        key: const Key('day-bars'),
        crossAxisAlignment: CrossAxisAlignment.end,
        // A fixed track: zero-height bars are not laid out at all, so every
        // day needs room for its tallest possible bar plus the label.
        children: [
          for (var i = 0; i < totals.length; i++)
            Expanded(
              child: Semantics(
                label: _dayLabel(totals[i]),
                container: true,
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Pins the column height so a short bar still occupies
                    // its slot instead of collapsing the row.
                    SizedBox(
                      height: _maxBarHeight,
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          // The baseline runs through every column, so the
                          // bars sit on one ruled line rather than floating.
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              height: 1,
                              color: MabuTheme.border,
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              key: const Key('day-bar'),
                              // A tally stroke, not a column: the chart keeps
                              // its air at every window width.
                              width: 18,
                              height: totals[i].seconds == 0
                                  ? _stubHeight
                                  // Seconds, never minutes: a 40 s hold must
                                  // still draw a bar.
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
                                  top: Radius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _weekdayInitials[DateTime.parse(totals[i].date).weekday -
                          1],
                      style: MabuTheme.labelStyle,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One virtualised history row: either a day header or a single hold.
sealed class _HistoryRow {
  const _HistoryRow();
}

class _DayHeaderRow extends _HistoryRow {
  const _DayHeaderRow({required this.date, required this.total});

  final String date;
  final int total;
}

class _SessionRow extends _HistoryRow {
  const _SessionRow(this.session);

  final Session session;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date, required this.total});

  final String date;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MabuTheme.border)),
      ),
      child: Text(
        '$date - ${formatDuration(total)}',
        style: const TextStyle(
          fontFamily: MabuTheme.serif,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
          color: MabuTheme.text,
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.onDelete});

  final Session session;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.only(left: 24, right: 8),
      horizontalTitleGap: 16,
      minLeadingWidth: 0,
      // A tally mark, not an avatar: one cinnabar stroke per hold.
      leading: Container(width: 3, height: 20, color: MabuTheme.cinnabar),
      title: Text(
        formatDuration(session.seconds),
        style: const TextStyle(
          fontFamily: MabuTheme.serif,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: MabuTheme.text,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      onLongPress: onDelete,
      // Long-press still works, but deletion is no longer hidden behind it.
      trailing: IconButton(
        tooltip: 'Delete hold',
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline, color: MabuTheme.muted),
      ),
    );
  }
}
