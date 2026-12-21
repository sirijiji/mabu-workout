// Pure stats helpers shared by the repository and the UI.

/// Formats a duration with explicit units: `40s`, `1m 15s`, `15m`, `0s`.
/// Every displayed duration names minutes or seconds so no bare clock number
/// can be mistaken for the other unit.
String formatDuration(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  if (m == 0) return '${s}s';
  if (s == 0) return '${m}m';
  return '${m}m ${s}s';
}

/// Spells out a duration for screen readers: `1 minute 15 seconds`.
String formatSpokenDuration(int seconds) {
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  final parts = <String>[
    if (minutes > 0) '$minutes ${minutes == 1 ? 'minute' : 'minutes'}',
    if (rest > 0) '$rest ${rest == 1 ? 'second' : 'seconds'}',
  ];
  return parts.isEmpty ? '0 seconds' : parts.join(' ');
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
