import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/stats.dart';

void main() {
  test('formatDuration always names its unit', () {
    expect(formatDuration(0), '0s');
    expect(formatDuration(1), '1s');
    expect(formatDuration(40), '40s');
    expect(formatDuration(60), '1m');
    expect(formatDuration(61), '1m 1s');
    expect(formatDuration(75), '1m 15s');
    expect(formatDuration(272), '4m 32s');
    expect(formatDuration(900), '15m');
  });

  test('formatSpokenDuration spells out minutes and seconds', () {
    expect(formatSpokenDuration(0), '0 seconds');
    expect(formatSpokenDuration(1), '1 second');
    expect(formatSpokenDuration(40), '40 seconds');
    expect(formatSpokenDuration(60), '1 minute');
    expect(formatSpokenDuration(61), '1 minute 1 second');
    expect(formatSpokenDuration(75), '1 minute 15 seconds');
    expect(formatSpokenDuration(900), '15 minutes');
  });

  test('lastNDates', () {
    expect(lastNDates(DateTime(2026, 11, 16), 7).length, 7);
    expect(lastNDates(DateTime(2026, 11, 16), 7).last, '2026-11-16');
    expect(lastNDates(DateTime(2026, 11, 16), 7).first, '2026-11-10');
  });

  test('streak ends today when today trained', () {
    expect(
      computeStreak({'2026-11-15', '2026-11-16'}, DateTime(2026, 11, 16)),
      2,
    );
  });

  test('streak ends yesterday when today not trained', () {
    expect(
      computeStreak({'2026-11-14', '2026-11-15'}, DateTime(2026, 11, 16)),
      2,
    );
  });

  test('gap breaks streak', () {
    expect(
      computeStreak({'2026-11-09', '2026-11-11'}, DateTime(2026, 11, 16)),
      0,
    );
  });

  test('empty', () {
    expect(computeStreak({}, DateTime(2026, 11, 16)), 0);
  });

  test('streak crosses a month boundary on local dates', () {
    expect(
      computeStreak({'2026-10-31', '2026-11-01'}, DateTime(2026, 11, 1)),
      2,
    );
  });

  test('streak crosses a leap-day boundary', () {
    expect(
      computeStreak({
        '2028-02-28',
        '2028-02-29',
        '2028-03-01',
      }, DateTime(2028, 3, 1)),
      3,
    );
  });

  test('lastNDates crosses a year boundary', () {
    expect(lastNDates(DateTime(2027, 1, 2), 3), [
      '2026-12-31',
      '2027-01-01',
      '2027-01-02',
    ]);
  });

  test('formatDate pads single-digit months and days', () {
    expect(formatDate(DateTime(2026, 3, 7, 23, 59)), '2026-03-07');
  });
}
