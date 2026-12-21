import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reminder_service.dart';

/// What happened when the reminder switch was toggled, so the UI can show an
/// honest message instead of blaming permission for every failure.
enum ReminderToggleResult { on, off, permissionDenied, scheduleFailed }

/// Owns the persisted reminder settings and keeps the scheduled notification
/// in sync. Defaults: disabled, 18:00.
class SettingsController extends ChangeNotifier {
  static const _kEnabled = 'reminder_enabled';
  static const _kHour = 'reminder_hour';
  static const _kMinute = 'reminder_minute';
  static const _kAudioCues = 'audio_cues_enabled';

  final ReminderService reminder;
  final SharedPreferences prefs;

  bool _enabled;
  int _hour;
  int _minute;
  bool _audioCuesEnabled;

  SettingsController({required this.reminder, required this.prefs})
    : _enabled = prefs.getBool(_kEnabled) ?? false,
      _hour = prefs.getInt(_kHour) ?? 18,
      _minute = prefs.getInt(_kMinute) ?? 0,
      _audioCuesEnabled = prefs.getBool(_kAudioCues) ?? true;

  bool get reminderEnabled => _enabled;
  int get reminderHour => _hour;
  int get reminderMinute => _minute;
  bool get audioCuesEnabled => _audioCuesEnabled;

  /// Persist the audio cue choice. Holds read it at start, so a change affects
  /// the next hold without touching one already running.
  Future<void> setAudioCuesEnabled(bool value) async {
    _audioCuesEnabled = value;
    await prefs.setBool(_kAudioCues, value);
    notifyListeners();
  }

  /// Toggle the reminder. When enabling fails the switch reverts and nothing
  /// stays scheduled, so the UI never promises a reminder the phone will not
  /// deliver. The result distinguishes permission denial from a scheduling
  /// failure so the notice can name the real problem.
  Future<ReminderToggleResult> setEnabled(bool value) async {
    if (!value) {
      try {
        await reminder.cancel();
      } catch (_) {
        // The reminder is off for us either way; a stale OS alarm may remain,
        // which is better than refusing to turn the switch off.
      }
      await _persistEnabled(false);
      return ReminderToggleResult.off;
    }

    var granted = false;
    try {
      granted = await reminder.requestPermission();
    } catch (_) {
      granted = false;
    }
    if (!granted) {
      await _persistEnabled(false);
      return ReminderToggleResult.permissionDenied;
    }

    try {
      await reminder.scheduleDaily(_hour, _minute);
    } catch (_) {
      await _persistEnabled(false);
      return ReminderToggleResult.scheduleFailed;
    }
    await _persistEnabled(true);
    return ReminderToggleResult.on;
  }

  /// Persist a new reminder time and reschedule when enabled. Returns false
  /// when the plugin refused: the old time and the old alarm stay in place,
  /// so the screen never shows a time the phone is not actually using.
  Future<bool> setTime(int hour, int minute) async {
    if (_enabled) {
      try {
        await reminder.scheduleDaily(hour, minute);
      } catch (_) {
        return false;
      }
    }
    _hour = hour;
    _minute = minute;
    await prefs.setInt(_kHour, hour);
    await prefs.setInt(_kMinute, minute);
    notifyListeners();
    return true;
  }

  /// Re-arms an enabled reminder at launch. The OS drops scheduled alarms on
  /// reboot or update; a failure keeps the stored setting so the next launch
  /// tries again. Returns false when the plugin refused.
  Future<bool> reconcile() async {
    if (!_enabled) return true;
    try {
      await reminder.scheduleDaily(_hour, _minute);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _persistEnabled(bool value) async {
    _enabled = value;
    await prefs.setBool(_kEnabled, value);
    notifyListeners();
  }
}
