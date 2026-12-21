import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/session_repository.dart';
import '../data/stats.dart';
import '../models/session.dart';
import 'seal_mark.dart';
import 'theme.dart';

const _weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _monthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Day-group heading in local, scannable form: `Today, 49s total`,
/// `Yesterday, 1m 35s total`, then `Mon 30 Nov, 5m total` (with the year only
/// when it is not the current one).
String formatDayHeading(String isoDate, DateTime now, int total) {
  final date = DateTime.parse(isoDate);
  // Compare calendar days in UTC, not local midnights: a DST transition makes
  // local midnights 23 or 25 hours apart and would shift "Today"/"Yesterday".
  final today = DateTime.utc(now.year, now.month, now.day);
  final day = DateTime.utc(date.year, date.month, date.day);
  final daysAgo = today.difference(day).inDays;
  final String label;
  if (daysAgo == 0) {
    label = 'Today';
  } else if (daysAgo == 1) {
    label = 'Yesterday';
  } else {
    final short =
        '${_weekdayShort[date.weekday - 1]} ${date.day} '
        '${_monthShort[date.month - 1]}';
    label = date.year == now.year ? short : '$short ${date.year}';
  }
  return '$label, ${formatDuration(total)} total';
}

/// History tab: last-7-days bars on top, holds grouped by day below.
/// Long-press a hold to delete it (with confirmation).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.repo,
    this.clock,
    this.onStart,
  });

  final SessionRepository repo;

  /// Injected clock — the "last 7 days" window follows it.
  final DateTime Function()? clock;

  /// When set, the empty state offers a button that starts a hold. The shell
  /// wires this to the Train tab; standalone embeds leave it off.
  final VoidCallback? onStart;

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
          // The whole page scrolls together so a large-text chart can grow
          // without squeezing the handle list or each other.
          child: CustomScrollView(
            slivers: [
              // The heading is data, not a spinner: it is present on the
              // first frame while the queries run.
              const SliverToBoxAdapter(child: _HistoryHeader()),
              // The week chart stays put even with no history at all; only
              // the day groups below it give way to the empty message.
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: MabuTheme.columnMaxWidth,
                      ),
                      child: _loaded
                          ? _WeekBars(totals: _totals)
                          : const _ChartSkeleton(),
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: Divider(height: 1)),
              if (!_loaded)
                const SliverToBoxAdapter(child: _HistorySkeleton())
              else if (rows.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyHistory(onStart: widget.onStart),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final row = rows[index];
                    return switch (row) {
                      _DayHeaderRow() => _DayHeader(
                        date: row.date,
                        total: row.total,
                        now: (widget.clock ?? DateTime.now)(),
                      ),
                      _SessionRow() => _SessionTile(
                        session: row.session,
                        onDelete: () => _confirmDelete(row.session.id!),
                      ),
                    };
                  }, childCount: rows.length),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: const Text('History', style: MabuTheme.headlineStyle),
          ),
          // A cinnabar tally rule under the heading: the page is ruled,
          // not carded.
          const SizedBox(height: 10),
          Container(width: 28, height: 2, color: MabuTheme.cinnabar),
        ],
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({this.onStart});

  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // SliverFillRemaining centres this in the space left below the chart and
    // lets it scroll when the seal and copy outgrow a short window.
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SealMark(size: 84, color: MabuTheme.muted),
            const SizedBox(height: 20),
            Text(
              'No holds yet.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: MabuTheme.muted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Hold your first mabu and it will be listed here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            if (onStart != null) ...[
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onStart,
                child: const Text('Start a hold'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading placeholder for the day list: ruled rows at the same rhythm as
/// real holds, keeping layout still until the query resolves.
class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading history',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Row(
                    children: [
                      Container(width: 3, height: 20, color: MabuTheme.surface),
                      const SizedBox(width: 16),
                      Container(
                        width: 72,
                        height: 14,
                        color: MabuTheme.surface,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading placeholder for the week chart: the same seven slots and 48 px
/// track as the live chart, drawn as stubs so the chart area is reserved.
class _ChartSkeleton extends StatelessWidget {
  const _ChartSkeleton();

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final largeText = scaler.scale(1) > 1.0;
    final Widget placeholder;
    if (largeText) {
      final rowHeight = scaler.scale(12) * 1.5 + 12;
      placeholder = Column(
        children: [
          for (var i = 0; i < 7; i++)
            SizedBox(
              height: rowHeight,
              child: Row(
                children: [
                  Container(width: 36, height: 14, color: MabuTheme.surface),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Container(height: 2, color: MabuTheme.border),
                  ),
                ],
              ),
            ),
        ],
      );
    } else {
      placeholder = SizedBox(
        height: 48,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Container(height: 2, color: MabuTheme.border),
                ),
              ),
          ],
        ),
      );
    }
    return Semantics(
      label: 'Loading last 7 days',
      child: ExcludeSemantics(child: placeholder),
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
        : '$weekday, ${formatSpokenDuration(total.seconds)}';
  }

  /// Widest three-letter weekday at the current text scale, so every short
  /// label gets one line and all seven bars start on the same spine.
  static double _weekdayLabelWidth(TextScaler scaler) {
    var width = 0.0;
    for (final short in _weekdayShort) {
      final painter = TextPainter(
        text: TextSpan(text: short, style: MabuTheme.labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      if (painter.width > width) width = painter.width;
    }
    return width + 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxSeconds = totals.fold<int>(
      0,
      (m, t) => t.seconds > m ? t.seconds : m,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final largeText = scaler.scale(1) > 1.0;
    // With enlarged text seven columns cannot hold seven totals at full size:
    // switch to horizontal ruled rows so bars and numbers both scale cleanly.
    if (largeText) {
      final labelWidth = _weekdayLabelWidth(scaler);
      return Semantics(
        label: 'Last 7 days',
        container: true,
        child: Column(
          key: const Key('day-bars'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < totals.length; i++)
              _WeekBarRow(
                total: totals[i],
                maxSeconds: maxSeconds,
                index: i,
                label: _dayLabel(totals[i]),
                labelWidth: labelWidth,
              ),
          ],
        ),
      );
    }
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
                      key: Key('day-initial-$i'),
                      style: MabuTheme.labelStyle,
                    ),
                    const SizedBox(height: 2),
                    // Sighted users get the number with its unit too: bar
                    // height alone cannot tell 1m from 1m 10s. Zero days keep
                    // the same reserved slot but print nothing, so every weekday
                    // initial sits on one baseline and the chart stays quiet
                    // when empty.
                    SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(12) * 1.5,
                      child: totals[i].seconds == 0
                          ? null
                          : Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: FittedBox(
                                key: Key('day-total-$i'),
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  formatDuration(totals[i].seconds),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: MabuTheme.text,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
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

/// One day of the large-text week chart: weekday, horizontal tally stroke,
/// and the day's printed total at the full system text size.
class _WeekBarRow extends StatelessWidget {
  const _WeekBarRow({
    required this.total,
    required this.maxSeconds,
    required this.index,
    required this.label,
    required this.labelWidth,
  });

  final DayTotal total;
  final int maxSeconds;
  final int index;
  final String label;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weekdayShort = _weekdayShort[DateTime.parse(total.date).weekday - 1];
    final zero = total.seconds == 0;
    final fraction = maxSeconds == 0 ? 0.0 : total.seconds / maxSeconds;
    return Semantics(
      label: label,
      container: true,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: labelWidth,
              child: Text(
                weekdayShort,
                key: Key('day-initial-$index'),
                maxLines: 1,
                softWrap: false,
                style: MabuTheme.labelStyle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final trackWidth = constraints.maxWidth;
                  final barWidth = zero
                      ? 2.0
                      : math.max(4.0, trackWidth * fraction);
                  return SizedBox(
                    height: 14,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Positioned.fill(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              height: 1,
                              color: MabuTheme.border,
                            ),
                          ),
                        ),
                        Container(
                          key: const Key('day-bar'),
                          width: barWidth,
                          height: zero ? 2 : 10,
                          decoration: BoxDecoration(
                            color: zero
                                ? theme.colorScheme.outlineVariant
                                : theme.colorScheme.primary,
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (!zero) ...[
              const SizedBox(width: 12),
              Text(
                formatDuration(total.seconds),
                key: Key('day-total-$index'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: MabuTheme.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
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
  const _DayHeader({
    required this.date,
    required this.total,
    required this.now,
  });

  final String date;
  final int total;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: MabuTheme.border)),
      ),
      child: Text(
        formatDayHeading(date, now, total),
        style: MabuTheme.dayHeadingStyle,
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
        style: MabuTheme.holdRowStyle,
      ),
      onLongPress: onDelete,
      // Long-press still works, but deletion is no longer hidden behind it.
      trailing: IconButton(
        tooltip: 'Delete hold',
        onPressed: onDelete,
        padding: EdgeInsets.zero,
        // M3's default 40 px icon button misses the 48 px touch target.
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        icon: const Icon(Icons.delete_outline, color: MabuTheme.muted),
      ),
    );
  }
}
