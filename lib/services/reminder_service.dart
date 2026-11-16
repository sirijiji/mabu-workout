import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Fixed id for the single daily reminder notification.
const reminderNotificationId = 1;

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
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _ensureInit();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    await _ensureInit();
    final now = tz.TZDateTime.now(tz.local);
    var when =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) {
      when = when.add(const Duration(days: 1));
    }
    await _plugin.zonedSchedule(
      reminderNotificationId,
      'Mabu Workout',
      'Time to train your 馬步 today.',
      when,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'mabu_reminder',
          'Daily reminder',
          channelDescription: 'Daily mabu training reminder',
          importance: Importance.defaultImportance,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _ensureInit();
    await _plugin.cancel(reminderNotificationId);
  }
}
