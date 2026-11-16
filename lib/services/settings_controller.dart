import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminder_service.dart';

/// Owns the persisted reminder settings and keeps the scheduled notification
/// in sync. Defaults: disabled, 18:00.
class SettingsController extends ChangeNotifier {
  static const _kEnabled = 'reminder_enabled';
  static const _kHour = 'reminder_hour';
  static const _kMinute = 'reminder_minute';

  final ReminderService reminder;
  final SharedPreferences prefs;

  bool _enabled;
  int _hour;
  int _minute;

  SettingsController({required this.reminder, required this.prefs})
      : _enabled = prefs.getBool(_kEnabled) ?? false,
        _hour = prefs.getInt(_kHour) ?? 18,
        _minute = prefs.getInt(_kMinute) ?? 0;

  bool get reminderEnabled => _enabled;
  int get reminderHour => _hour;
  int get reminderMinute => _minute;

  /// Toggle the reminder. Returns false when it stayed off (permission
  /// denied). A denied enable reverts the switch and schedules nothing.
  Future<bool> setEnabled(bool value) async {
    if (!value) {
      await reminder.cancel();
      _enabled = false;
      await prefs.setBool(_kEnabled, false);
      notifyListeners();
      return true;
    }

    final granted = await reminder.requestPermission();
    if (!granted) {
      _enabled = false;
      await prefs.setBool(_kEnabled, false);
      notifyListeners();
      return false;
    }

    await reminder.scheduleDaily(_hour, _minute);
    _enabled = true;
    await prefs.setBool(_kEnabled, true);
    notifyListeners();
    return true;
  }

  /// Persist a new reminder time and reschedule only when enabled.
  Future<void> setTime(int hour, int minute) async {
    _hour = hour;
    _minute = minute;
    await prefs.setInt(_kHour, hour);
    await prefs.setInt(_kMinute, minute);
    if (_enabled) {
      await reminder.scheduleDaily(hour, minute);
    }
    notifyListeners();
  }
}
