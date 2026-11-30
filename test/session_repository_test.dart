import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late SessionRepository repo;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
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

  // Aggregate-query tests use dates relative to DateTime.now() —
  // todaySeconds() compares against the real local today.
  test('two holds same day sum once in totals', () async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 60,
      startedAt: DateTime(now.year, now.month, now.day, 8),
    );
    await repo.insert(
      seconds: 90,
      startedAt: DateTime(now.year, now.month, now.day, 20),
    );
    final totals = await repo.lastNDayTotals(7);
    expect(totals.length, 7);
    expect(totals.last.seconds, 150);
    expect(totals.last.count, 2);
    expect(await repo.todaySeconds(), 150);
  });

  test('bestSeconds picks max', () async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 60,
      startedAt: now.subtract(const Duration(days: 1)),
    );
    await repo.insert(seconds: 90, startedAt: now);
    expect(await repo.bestSeconds(), 90);
  });

  test('bestSeconds zero when empty', () async {
    expect(await repo.bestSeconds(), 0);
  });

  test('streakDays over real rows', () async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 60,
      startedAt: now.subtract(const Duration(days: 1)),
    );
    await repo.insert(seconds: 60, startedAt: now);
    expect(await repo.streakDays(), 2);
  });

  test('groupedByDay newest day first', () async {
    final now = DateTime.now();
    await repo.insert(
      seconds: 60,
      startedAt: now.subtract(const Duration(days: 1)),
    );
    await repo.insert(seconds: 90, startedAt: now);
    final grouped = await repo.groupedByDay();
    expect(grouped.length, 2);
    final dates = grouped.keys.toList();
    expect(dates.first.compareTo(dates.last), greaterThan(0));
    expect(grouped[dates.first]!.single.seconds, 90);
  });

  test('notifies listeners on insert and delete', () async {
    var notified = 0;
    repo.addListener(() => notified++);

    final s = await repo.insert(seconds: 30, startedAt: DateTime.now());
    expect(notified, 1);

    await repo.delete(s.id!);
    expect(notified, 2);
  });

  group('injected clock', () {
    // 2026-11-01T00:10 local — a moment a UTC-based "today" would disagree on.
    final now = DateTime(2026, 11, 1, 0, 10);

    setUp(() {
      repo = SessionRepository(AppDatabase(), clock: () => now);
    });

    test('todaySeconds uses the injected local day', () async {
      await repo.insert(seconds: 45, startedAt: DateTime(2026, 11, 1, 0, 5));
      await repo.insert(seconds: 30, startedAt: DateTime(2026, 10, 31, 23, 55));
      expect(await repo.todaySeconds(), 45);
    });

    test('streakDays ends on the injected day', () async {
      await repo.insert(seconds: 10, startedAt: DateTime(2026, 11, 1, 0, 1));
      await repo.insert(seconds: 10, startedAt: DateTime(2026, 10, 31, 23, 0));
      await repo.insert(seconds: 10, startedAt: DateTime(2026, 10, 30, 12, 0));
      expect(await repo.streakDays(), 3);
    });

    test('lastNDayTotals window ends on the injected day', () async {
      await repo.insert(seconds: 20, startedAt: DateTime(2026, 11, 1, 0, 1));
      final totals = await repo.lastNDayTotals(7);
      expect(totals.map((t) => t.date), [
        '2026-10-26',
        '2026-10-27',
        '2026-10-28',
        '2026-10-29',
        '2026-10-30',
        '2026-10-31',
        '2026-11-01',
      ]);
      expect(totals.last.seconds, 20);
      expect(totals.first.seconds, 0);
    });
  });

  test('DayTotal value equality', () {
    expect(
      const DayTotal(date: '2026-11-01', seconds: 30, count: 1),
      const DayTotal(date: '2026-11-01', seconds: 30, count: 1),
    );
    expect(
      const DayTotal(date: '2026-11-01', seconds: 30, count: 1),
      isNot(const DayTotal(date: '2026-11-01', seconds: 31, count: 1)),
    );
    expect(
      const DayTotal(date: '2026-11-01', seconds: 30, count: 1).hashCode,
      const DayTotal(date: '2026-11-01', seconds: 30, count: 1).hashCode,
    );
    expect(
      const DayTotal(date: '2026-11-01', seconds: 30, count: 1).toString(),
      'DayTotal(2026-11-01, 30s, 1 holds)',
    );
  });
}
