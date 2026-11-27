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

  /// Toggle the reminder. Returns false when it stayed off — permission
  /// denied, or the notification plugin failed. Either way the switch reverts
  /// and nothing stays scheduled, so the UI never promises a reminder the
  /// phone will not deliver.
  Future<bool> setEnabled(bool value) async {
    if (!value) {
      try {
        await reminder.cancel();
      } catch (_) {
        // The reminder is off for us either way; a stale OS alarm may remain,
        // which is better than refusing to turn the switch off.
      }
      await _persistEnabled(false);
      return true;
    }

    var granted = false;
    try {
      granted = await reminder.requestPermission();
    } catch (_) {
      granted = false;
    }
    if (!granted) {
      await _persistEnabled(false);
      return false;
    }

    try {
      await reminder.scheduleDaily(_hour, _minute);
    } catch (_) {
      await _persistEnabled(false);
      return false;
    }
    await _persistEnabled(true);
    return true;
  }

  /// Persist a new reminder time and reschedule only when enabled.
  Future<void> setTime(int hour, int minute) async {
    _hour = hour;
    _minute = minute;
    await prefs.setInt(_kHour, hour);
    await prefs.setInt(_kMinute, minute);
    if (_enabled) {
      try {
        await reminder.scheduleDaily(hour, minute);
      } catch (_) {
        // Keep the switch and the time: the next successful schedule (or an
        // app restart) picks the new time up.
      }
    }
    notifyListeners();
  }

  Future<void> _persistEnabled(bool value) async {
    _enabled = value;
    await prefs.setBool(_kEnabled, value);
    notifyListeners();
  }
}
