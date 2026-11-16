import '../models/session.dart';
import 'app_database.dart';

/// CRUD + (later) aggregate queries over the `sessions` table.
class SessionRepository {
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
  }
}
