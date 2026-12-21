import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Fixed id for the single daily reminder notification.
const reminderNotificationId = 1;

/// Initializes the timezone database and pins [tz.local] to the device's IANA
/// zone. `initializeTimeZones()` alone leaves local at `Etc/UTC`, which would
/// shift a user's 18:00 reminder by their UTC offset.
Future<tz.Location> configureLocalTimeZone({
  Future<String> Function()? zoneName,
}) async {
  tzdata.initializeTimeZones();
  final name = await (zoneName ?? _deviceZoneName)();
  final location = resolveLocalTimeZone(name);
  tz.setLocalLocation(location);
  return location;
}

Future<String> _deviceZoneName() async =>
    (await FlutterTimezone.getLocalTimezone()).identifier;

const _zoneAliases = <String, String>{
  'GMT': 'Etc/GMT',
  'UTC': 'Etc/UTC',
  'Z': 'Etc/UTC',
  'Zulu': 'Etc/UTC',
  'Universal': 'Etc/UTC',
  'Greenwich': 'Etc/GMT',
  'UCT': 'Etc/UCT',
  'Etc/Universal': 'Etc/UTC',
  'Etc/Zulu': 'Etc/UTC',
  'Etc/Greenwich': 'Etc/GMT',
};

final _offsetZone = RegExp(
  r'^(?:GMT|UTC)?([+-])(\d{1,2})(?::?(\d{2}))?$',
  caseSensitive: false,
);

/// Resolves the name reported by the platform to a timezone database location.
///
/// Android can report aliases (`GMT`, `UTC`) or fixed offsets (`GMT+01:00`)
/// that `getLocation` does not contain. Known names resolve normally, aliases
/// map to their Etc equivalents, fixed offsets become fixed-offset Locations,
/// and anything still unknown keeps the device's current UTC offset rather
/// than silently scheduling in UTC.
tz.Location resolveLocalTimeZone(String platformName) {
  final name = platformName.trim();
  final canonical = _zoneAliases[name] ?? name;
  if (canonical.isNotEmpty) {
    try {
      return tz.getLocation(canonical);
    } on tz.LocationNotFoundException {
      // Fall through to fixed-offset and current-offset handling.
    }
  }

  final match = _offsetZone.firstMatch(name);
  if (match != null) {
    final sign = match.group(1) == '+' ? 1 : -1;
    final hours = int.parse(match.group(2)!);
    final minutes = int.parse(match.group(3) ?? '0');
    if (hours <= 14 && minutes < 60) {
      final offset = Duration(hours: sign * hours, minutes: sign * minutes);
      final label = name.isEmpty ? 'UTC' : name;
      return tz.Location(label, [tz.minTime], [0], [
        tz.TimeZone(offset, isDst: false, abbreviation: label),
      ]);
    }
  }

  final fallbackOffset = DateTime.now().timeZoneOffset;
  final label = name.isEmpty ? 'UTC' : name;
  return tz.Location(label, [tz.minTime], [0], [
    tz.TimeZone(fallbackOffset, isDst: false, abbreviation: label),
  ]);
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
