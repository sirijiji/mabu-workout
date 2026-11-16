import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SessionRepository repo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    repo = SessionRepository(AppDatabase());
  });

  test('inserts and reads back newest first', () async {
    await repo.insert(seconds: 60, startedAt: DateTime(2026, 11, 15, 8));
    await repo.insert(seconds: 90, startedAt: DateTime(2026, 11, 16, 7, 30));
    final all = await repo.allSessions();
    expect(all.length, 2);
    expect(all.first.seconds, 90);
    expect(all.first.date, '2026-11-16');
  });

  test('rejects zero hold', () async {
    expect(
      () => repo.insert(seconds: 0, startedAt: DateTime(2026, 11, 16)),
      throwsArgumentError,
    );
  });

  test('delete removes row', () async {
    final s = await repo.insert(
      seconds: 30,
      startedAt: DateTime(2026, 11, 16, 9),
    );
    expect(await repo.allSessions(), hasLength(1));
    await repo.delete(s.id!);
    expect(await repo.allSessions(), isEmpty);
  });
}
