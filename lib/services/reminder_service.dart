import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Fixed id for the single daily reminder notification.
const reminderNotificationId = 1;

/// Initializes the timezone database and pins [tz.local] to the device's IANA
/// zone. `initializeTimeZones()` alone leaves local at `Etc/UTC`, which would
/// shift a user's 18:00 reminder by their UTC offset.
Future<void> configureLocalTimeZone({
  Future<String> Function()? zoneName,
}) async {
  tzdata.initializeTimeZones();
  final name =
      await (zoneName ??
          () async => (await FlutterTimezone.getLocalTimezone()).identifier)();
  tz.setLocalLocation(tz.getLocation(name));
}

/// Daily reminder plumbing. Injectable so tests never touch the plugin.
abstract class ReminderService {
  /// Requests the Android 13+ notification permission; true when granted
  /// (or when the platform has no runtime permission).
  Future<bool> requestPermission();

  /// (Re)schedules the daily reminder at [hour]:[minute] local time.
  Future<void> scheduleDaily(int hour, int minute);

  Future<void> cancel();
}

class ReminderServiceImpl implements ReminderService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        // A monochrome drawable, not the adaptive launcher icon: Android tints
        // notification small icons to one silhouette.
        android: AndroidInitializationSettings('ic_stat_mabu'),
      ),
    );
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _ensureInit();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    await _ensureInit();
    // Refresh on every schedule so a timezone change while the app is open
    // still produces a local-time alarm.
    await configureLocalTimeZone();
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      id: reminderNotificationId,
      title: 'Mabu Workout',
      body: 'Time to train your 馬步 today.',
      scheduledDate: when,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'mabu_reminder',
          'Daily reminder',
          channelDescription: 'Daily mabu training reminder',
          icon: 'ic_stat_mabu',
          importance: Importance.defaultImportance,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _ensureInit();
    await _plugin.cancel(id: reminderNotificationId);
  }
}
