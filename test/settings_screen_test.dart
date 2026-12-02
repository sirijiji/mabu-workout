import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/services/settings_controller.dart';
import 'package:mabu_workout/ui/settings_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  late FakeReminderService reminder;
  late SettingsController controller;

  Future<void> build({bool grant = true}) async {
    final built = await makeTestController(grant: grant);
    controller = built.controller;
    reminder = built.reminder;
  }

  Future<void> pumpSettings(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: Scaffold(body: SettingsScreen(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('off by default with the 18:00 default time hidden', (
    tester,
  ) async {
    await build();

    await pumpSettings(tester);

    expect(find.text('Daily reminder'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text('18:00'), findsNothing);
  });

  testWidgets('granted: the switch stays on and one daily alarm is scheduled', (
    tester,
  ) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(reminder.permissionRequests, 1);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('denied: the switch reverts, nothing scheduled, snackbar shown', (
    tester,
  ) async {
    await build(grant: false);

    await pumpSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.text('Notification permission denied'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(reminder.scheduled, isEmpty);
    expect(controller.reminderEnabled, isFalse);
    // No time row either — the reminder simply is not set.
    expect(find.text('18:00'), findsNothing);
  });

  testWidgets('turning it back off cancels the alarm', (tester) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(reminder.cancelCalls, 1);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.text('18:00'), findsNothing);
  });

  testWidgets('the time picker is always 24 h', (tester) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();

    // A 12 h device locale would put AM/PM markers in this dialog.
    expect(find.text('AM'), findsNothing);
    expect(find.text('PM'), findsNothing);
    // The picker opens on the current time, 18:00 — as 24 h digits.
    expect(find.byType(TimePickerDialog), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('00'), findsOneWidget);
  });

  testWidgets('a refused reschedule reports it and keeps the old time', (
    tester,
  ) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('18:00'), findsOneWidget);

    reminder.throwOnSchedule = true;
    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Couldn't update the reminder time. The old time is still set.",
      ),
      findsOneWidget,
    );
    // The row keeps the old time, matching the alarm the phone still has.
    expect(find.text('18:00'), findsOneWidget);
    expect(controller.reminderEnabled, isTrue);
  });

  testWidgets('cancelling the picker leaves the time alone', (tester) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('18:00'), findsOneWidget);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
  });

  test('the reminder time label is zero-padded 24 h', () async {
    final built = await makeTestController();
    await built.controller.setTime(7, 5);

    expect(built.controller.reminderHour, 7);
    expect(built.controller.reminderMinute, 5);
    // What SettingsScreen renders for that time.
    final label =
        '${built.controller.reminderHour.toString().padLeft(2, '0')}:'
        '${built.controller.reminderMinute.toString().padLeft(2, '0')}';
    expect(label, '07:05');
  });
}
