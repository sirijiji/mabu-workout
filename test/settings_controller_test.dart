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
    final ok = await c.setEnabled(true);

    expect(ok, isTrue);
    expect(c.reminderEnabled, isTrue);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
    expect(prefs.getBool('reminder_enabled'), isTrue);
  });

  test('enable denied reverts and does not schedule', () async {
    reminder.grant = false;
    final c = SettingsController(reminder: reminder, prefs: prefs);
    final ok = await c.setEnabled(true);

    expect(ok, isFalse);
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

    await c.setTime(7, 30);
    expect(reminder.scheduled, isEmpty);
    expect(prefs.getInt('reminder_hour'), 7);
    expect(prefs.getInt('reminder_minute'), 30);

    await c.setEnabled(true);
    await c.setTime(6, 45);
    expect(reminder.scheduled.last, (hour: 6, minute: 45));
  });

  test('a scheduling failure leaves the reminder off', () async {
    reminder.throwOnSchedule = true;
    final c = SettingsController(reminder: reminder, prefs: prefs);

    final ok = await c.setEnabled(true);

    expect(ok, isFalse);
    expect(c.reminderEnabled, isFalse);
    expect(prefs.getBool('reminder_enabled'), isFalse);
  });

  test('an exception from the permission channel reads as denied', () async {
    reminder.throwOnPermission = true;
    final c = SettingsController(reminder: reminder, prefs: prefs);

    final ok = await c.setEnabled(true);

    expect(ok, isFalse);
    expect(c.reminderEnabled, isFalse);
    expect(reminder.scheduled, isEmpty);
  });

  test('a failed reschedule keeps the stored time and the switch', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);
    await c.setEnabled(true);
    reminder.throwOnSchedule = true;

    await c.setTime(6, 45);

    // The new time is remembered even though the plugin refused.
    expect(c.reminderHour, 6);
    expect(c.reminderMinute, 45);
    expect(prefs.getInt('reminder_hour'), 6);
    expect(c.reminderEnabled, isTrue);
  });

  test('a failed cancel still turns the reminder off', () async {
    final c = SettingsController(reminder: reminder, prefs: prefs);
    await c.setEnabled(true);
    reminder.throwOnCancel = true;

    final ok = await c.setEnabled(false);

    expect(ok, isTrue);
    expect(c.reminderEnabled, isFalse);
    expect(prefs.getBool('reminder_enabled'), isFalse);
  });
}
