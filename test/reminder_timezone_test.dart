import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/services/reminder_service.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  test(
    'reminder timezone follows the device IANA zone, including DST',
    () async {
      addTearDown(() => tz.setLocalLocation(tz.UTC));

      await configureLocalTimeZone(zoneName: () async => 'Europe/Paris');

      expect(tz.local.name, 'Europe/Paris');
      final winter = tz.TZDateTime(tz.local, 2026, 1, 15, 18);
      final summer = tz.TZDateTime(tz.local, 2026, 7, 15, 18);
      expect(winter.toUtc().hour, 17);
      expect(summer.toUtc().hour, 16);
    },
  );

  test('GMT and UTC aliases resolve instead of throwing', () async {
    addTearDown(() => tz.setLocalLocation(tz.UTC));

    for (final name in ['GMT', 'UTC', 'Etc/UTC', 'Etc/GMT']) {
      await configureLocalTimeZone(zoneName: () async => name);
      expect(tz.local.currentTimeZone.offset, Duration.zero, reason: name);
      final local = tz.TZDateTime(tz.local, 2026, 1, 15, 18);
      expect(local.toUtc().hour, 18, reason: name);
    }
  });

  test('fixed-offset platform IDs resolve as fixed offsets', () {
    addTearDown(() => tz.setLocalLocation(tz.UTC));

    final plusOne = resolveLocalTimeZone('GMT+01:00');
    expect(plusOne.currentTimeZone.offset, const Duration(hours: 1));
    expect(tz.TZDateTime(plusOne, 2026, 1, 15, 18).toUtc().hour, 17);

    final minusFiveThirty = resolveLocalTimeZone('GMT-05:30');
    expect(
      minusFiveThirty.currentTimeZone.offset,
      const Duration(hours: -5, minutes: -30),
    );
    expect(
      tz.TZDateTime(minusFiveThirty, 2026, 1, 15, 18).toUtc(),
      DateTime.utc(2026, 1, 15, 23, 30),
    );
  });

  test('unknown platform IDs fall back to the current local offset', () {
    final fallback = resolveLocalTimeZone('Mars/Olympus');
    expect(fallback.currentTimeZone.offset, DateTime.now().timeZoneOffset);
  });
}
