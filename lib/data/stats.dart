// Pure stats helpers shared by the repository and the UI.

/// Formats a duration as `m:ss` (`272 → '4:32'`, `0 → '0:00'`).
String formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// The last [n] local dates ending at [today] (inclusive), oldest → newest,
/// each formatted `'yyyy-MM-dd'`.
List<String> lastNDates(DateTime today, int n) {
  return List.generate(n, (i) {
    final d = today.subtract(Duration(days: n - 1 - i));
    return formatDate(d);
  });
}

String formatDate(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

/// Consecutive trained days ending today (if [dates] contains today) or
/// yesterday (if it doesn't — the streak isn't broken until the day ends).
int computeStreak(Set<String> dates, DateTime today) {
  if (dates.isEmpty) return 0;
  var day = dates.contains(formatDate(today))
      ? today
      : today.subtract(const Duration(days: 1));
  var streak = 0;
  while (dates.contains(formatDate(day))) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}
