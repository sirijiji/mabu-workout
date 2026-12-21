import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/services/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  late FakeReminderService reminder;
  late SharedPreferences prefs;

  setUp(() async {
    reminder = FakeReminderService();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('enable with permission schedules and persists', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);
    final result = await c.setEnabled(true);

    expect(result, ReminderToggleResult.on);
    expect(c.reminderEnabled, isTrue);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
    expect(prefs.getBool('reminder_enabled'), isTrue);
  });

  test('enable denied reverts and does not schedule', () async {
    reminder.grant = false;
    final c = SettingsController(reminder: reminder, prefs: prefs);
    final result = await c.setEnabled(true);

    expect(result, ReminderToggleResult.permissionDenied);
    expect(c.reminderEnabled, isFalse);
    expect(reminder.scheduled, isEmpty);
    expect(prefs.getBool('reminder_enabled'), isFalse);
  });

  test('disable cancels', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);
    await c.setEnabled(true);
    await c.setEnabled(false);

    expect(reminder.cancelCalls, 1);
    expect(c.reminderEnabled, isFalse);
    expect(prefs.getBool('reminder_enabled'), isFalse);
  });

  test('setTime reschedules only when enabled', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);

    expect(await c.setTime(7, 30), isTrue);
    expect(reminder.scheduled, isEmpty);
    expect(prefs.getInt('reminder_hour'), 7);
    expect(prefs.getInt('reminder_minute'), 30);

    await c.setEnabled(true);
    expect(await c.setTime(6, 45), isTrue);
    expect(reminder.scheduled.last, (hour: 6, minute: 45));
  });

  test('a scheduling failure leaves the reminder off', () async {
    reminder.throwOnSchedule = true;
    final c = SettingsController(reminder: reminder, prefs: prefs);

    final result = await c.setEnabled(true);

    expect(result, ReminderToggleResult.scheduleFailed);
    expect(c.reminderEnabled, isFalse);
    expect(prefs.getBool('reminder_enabled'), isFalse);
  });

  test('an exception from the permission channel reads as denied', () async {
    reminder.throwOnPermission = true;
    final c = SettingsController(reminder: reminder, prefs: prefs);

    final result = await c.setEnabled(true);

    expect(result, ReminderToggleResult.permissionDenied);
    expect(c.reminderEnabled, isFalse);
    expect(reminder.scheduled, isEmpty);
  });

  test('a failed reschedule keeps the old time and reports it', () async {
    SharedPreferences.setMockInitialValues({
      'reminder_hour': 18,
      'reminder_minute': 0,
    });
    prefs = await SharedPreferences.getInstance();
    final c = SettingsController(reminder: reminder, prefs: prefs);
    await c.setEnabled(true);
    reminder.throwOnSchedule = true;

    final ok = await c.setTime(6, 45);

    // Both the UI and the OS keep the old time: no silent gap between them.
    expect(ok, isFalse);
    expect(c.reminderHour, 18);
    expect(c.reminderMinute, 0);
    expect(prefs.getInt('reminder_hour'), 18);
    expect(prefs.getInt('reminder_minute'), 0);
    expect(c.reminderEnabled, isTrue);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
  });

  test('launch reconciles an enabled reminder at the stored time', () async {
    SharedPreferences.setMockInitialValues({
      'reminder_enabled': true,
      'reminder_hour': 6,
      'reminder_minute': 45,
    });
    prefs = await SharedPreferences.getInstance();
    final c = SettingsController(reminder: reminder, prefs: prefs);

    expect(await c.reconcile(), isTrue);
    expect(reminder.scheduled, [(hour: 6, minute: 45)]);
  });

  test('launch leaves a disabled reminder unscheduled', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);

    expect(await c.reconcile(), isTrue);
    expect(reminder.scheduled, isEmpty);
    expect(reminder.permissionRequests, 0);
  });

  test(
    'a failed launch reconcile keeps the setting for the next launch',
    () async {
      SharedPreferences.setMockInitialValues({
        'reminder_enabled': true,
        'reminder_hour': 7,
        'reminder_minute': 30,
      });
      prefs = await SharedPreferences.getInstance();
      reminder.throwOnSchedule = true;
      final c = SettingsController(reminder: reminder, prefs: prefs);

      expect(await c.reconcile(), isFalse);
      expect(c.reminderEnabled, isTrue);
      expect(prefs.getBool('reminder_enabled'), isTrue);
      expect(prefs.getInt('reminder_hour'), 7);
    },
  );

  test('audio cues default on and persist a change', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);
    var notified = 0;
    c.addListener(() => notified++);

    expect(c.audioCuesEnabled, isTrue);

    await c.setAudioCuesEnabled(false);
    expect(c.audioCuesEnabled, isFalse);
    expect(prefs.getBool('audio_cues_enabled'), isFalse);
    expect(notified, 1);

    await c.setAudioCuesEnabled(true);
    expect(c.audioCuesEnabled, isTrue);
    expect(prefs.getBool('audio_cues_enabled'), isTrue);
    expect(notified, 2);
  });

  test('stored audio cues preference is read at startup', () async {
    SharedPreferences.setMockInitialValues({'audio_cues_enabled': false});
    prefs = await SharedPreferences.getInstance();
    final c = SettingsController(reminder: reminder, prefs: prefs);

    expect(c.audioCuesEnabled, isFalse);
  });

  test('a failed cancel still turns the reminder off', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);
    await c.setEnabled(true);
    reminder.throwOnCancel = true;

    final result = await c.setEnabled(false);

    expect(result, ReminderToggleResult.off);
    expect(c.reminderEnabled, isFalse);
    expect(prefs.getBool('reminder_enabled'), isFalse);
  });
}
