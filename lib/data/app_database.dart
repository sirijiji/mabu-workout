import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the app's sqflite database.
///
/// `path == null` opens an in-memory database (widget/unit tests);
/// `factory == null` uses the platform sqflite factory.
class AppDatabase {
  final String? path;
  final DatabaseFactory? factory;

  AppDatabase({this.path, this.factory});

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await (factory ?? databaseFactory).openDatabase(
      path ?? inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        // Our own `database` getter caches the handle; without this, sqflite
        // shares one `:memory:` database across every AppDatabase (tests leak).
        singleInstance: false,
        onCreate: (db, version) async {
          await db.execute('''
          CREATE TABLE sessions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            startedAt INTEGER NOT NULL,
            seconds INTEGER NOT NULL
          )
        ''');
        },
      ),
    );
    return _db!;
  }

  /// Releases the handle; the next [database] access reopens.
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null) await db.close();
  }
}

/// Local `'yyyy-MM-dd'` for a moment. Kept next to the DB schema because the
/// date column's format is part of the storage contract.
String formatDateLocal(DateTime d) {
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

/// Resolve the production database file path.
Future<String> defaultDatabasePath() async {
  return p.join(await getDatabasesPath(), 'mabu_workout.db');
}
