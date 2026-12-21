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
}
