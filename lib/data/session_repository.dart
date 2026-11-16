import 'package:flutter/foundation.dart';

import '../models/session.dart';
import 'app_database.dart';
import 'stats.dart';

/// A day's summed hold seconds and hold count (zero-days included).
class DayTotal {
  final String date;
  final int seconds;
  final int count;

  const DayTotal({required this.date, required this.seconds, required this.count});
}

/// CRUD + aggregate queries over the `sessions` table. Notifies listeners
/// after every insert/delete so screens sharing it stay live.
class SessionRepository extends ChangeNotifier {
  final AppDatabase db;

  SessionRepository(this.db);

  Future<Session> insert({
    required int seconds,
    required DateTime startedAt,
  }) {
    if (seconds <= 0) {
      throw ArgumentError.value(seconds, 'seconds', 'must be > 0');
    }
    final session = Session(
      date: formatDateLocal(startedAt),
      startedAt: startedAt.millisecondsSinceEpoch,
      seconds: seconds,
    );
    return _insert(session);
  }

  Future<Session> _insert(Session s) async {
    final database = await db.database;
    final id = await database.insert('sessions', s.toMap());
    notifyListeners();
    return Session(
      id: id,
      date: s.date,
      startedAt: s.startedAt,
      seconds: s.seconds,
    );
  }

  /// All holds, newest first.
  Future<List<Session>> allSessions() async {
    final database = await db.database;
    final rows = await database.query(
      'sessions',
      orderBy: 'startedAt DESC',
    );
    return rows.map(Session.fromMap).toList();
  }

  Future<void> delete(int id) async {
    final database = await db.database;
    await database.delete('sessions', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  /// Longest single hold, 0 if none.
  Future<int> bestSeconds() async {
    final all = await allSessions();
    if (all.isEmpty) return 0;
    return all.map((s) => s.seconds).reduce((a, b) => a > b ? a : b);
  }

  /// Sum of seconds held today (local), 0 if none.
  Future<int> todaySeconds() async {
    final today = formatDate(DateTime.now());
    final all = await allSessions();
    return all
        .where((s) => s.date == today)
        .fold<int>(0, (sum, s) => sum + s.seconds);
  }

  /// Consecutive-day streak over all recorded holds.
  Future<int> streakDays() async {
    final all = await allSessions();
    return computeStreak(all.map((s) => s.date).toSet(), DateTime.now());
  }

  /// Totals for the last [n] local days, oldest → newest, zero-days included.
  Future<List<DayTotal>> lastNDayTotals(int n) async {
    final today = DateTime.now();
    final dates = lastNDates(today, n);
    final totals = {
      for (final d in dates) d: DayTotal(date: d, seconds: 0, count: 0),
    };
    final all = await allSessions();
    for (final s in all) {
      final t = totals[s.date];
      if (t != null) {
        totals[s.date] = DayTotal(
          date: s.date,
          seconds: t.seconds + s.seconds,
          count: t.count + 1,
        );
      }
    }
    return dates.map((d) => totals[d]!).toList();
  }

  /// Sessions grouped by local day, newest day first; rows within a day stay
  /// newest-first (inherited from [allSessions]).
  Future<Map<String, List<Session>>> groupedByDay() async {
    final all = await allSessions();
    final groups = <String, List<Session>>{};
    for (final s in all) {
      (groups[s.date] ??= []).add(s);
    }
    return groups;
  }
}
