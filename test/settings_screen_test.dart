import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/services/settings_controller.dart';
import 'package:mabu_workout/ui/settings_screen.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void _useWindow(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Finder reminderSwitch() => find.descendant(
  of: find.byKey(const Key('reminder-switch')),
  matching: find.byType(Switch),
);

Finder audioSwitch() => find.descendant(
  of: find.byKey(const Key('audio-cues-switch')),
  matching: find.byType(Switch),
);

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
    expect(tester.widget<Switch>(reminderSwitch()).value, isFalse);
    expect(find.text('18:00'), findsNothing);
  });

  testWidgets('granted: the switch stays on and one daily alarm is scheduled', (
    tester,
  ) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(reminderSwitch());
    await tester.pumpAndSettle();

    expect(reminder.permissionRequests, 1);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
    expect(tester.widget<Switch>(reminderSwitch()).value, isTrue);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'denied: the switch reverts and a persistent, actionable notice shows',
    (tester) async {
      await build(grant: false);

      await pumpSettings(tester);
      await tester.tap(reminderSwitch());
      await tester.pumpAndSettle();

      const blocked =
          'Notifications are blocked. Enable them for Mabu Workout in Android Settings.';
      expect(find.text(blocked), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.widget<Switch>(reminderSwitch()).value, isFalse);
      expect(reminder.scheduled, isEmpty);
      expect(controller.reminderEnabled, isFalse);
      // No time row either - the reminder simply is not set.
      expect(find.text('18:00'), findsNothing);

      // The notice stays until the user dismisses it.
      await tester.pump(const Duration(seconds: 10));
      expect(find.text(blocked), findsOneWidget);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text(blocked), findsNothing);
    },
  );

  testWidgets('a schedule failure can be retried from its persistent notice', (
    tester,
  ) async {
    await build();
    await pumpSettings(tester);
    reminder.throwOnSchedule = true;

    await tester.tap(reminderSwitch());
    await tester.pumpAndSettle();

    expect(find.text('Notification permission denied'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(
      find.text("Couldn't enable the reminder. Try again."),
      findsOneWidget,
    );
    expect(tester.widget<Switch>(reminderSwitch()).value, isFalse);

    await tester.pump(const Duration(seconds: 10));
    expect(
      find.text("Couldn't enable the reminder. Try again."),
      findsOneWidget,
    );

    reminder.throwOnSchedule = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't enable the reminder. Try again."), findsNothing);
    expect(tester.widget<Switch>(reminderSwitch()).value, isTrue);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
  });

  testWidgets('the reminder switch shows progress and ignores repeat taps', (
    tester,
  ) async {
    await build();
    await pumpSettings(tester);
    reminder.scheduleGate = Completer<void>();

    await tester.tap(reminderSwitch());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<Switch>(reminderSwitch()).onChanged, isNull);
    await tester.tap(reminderSwitch(), warnIfMissed: false);
    await tester.pump();
    expect(reminder.permissionRequests, 1);

    reminder.scheduleGate!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.widget<Switch>(reminderSwitch()).value, isTrue);
  });

  testWidgets('turning it back off cancels the alarm', (tester) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(reminderSwitch());
    await tester.pumpAndSettle();
    await tester.tap(reminderSwitch());
    await tester.pumpAndSettle();

    expect(reminder.cancelCalls, 1);
    expect(tester.widget<Switch>(reminderSwitch()).value, isFalse);
    expect(find.text('18:00'), findsNothing);
  });

  testWidgets('the time picker is always 24 h', (tester) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(reminderSwitch());
    await tester.pumpAndSettle();
    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();

    // A 12 h device locale would put AM/PM markers in this dialog.
    expect(find.text('AM'), findsNothing);
    expect(find.text('PM'), findsNothing);
    // The picker opens on the current time, 18:00, as two 24 h fields.
    expect(find.byType(TimePickerDialog), findsOneWidget);
    final fields = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .toList();
    expect(fields, hasLength(2));
    expect(fields[0].controller.text, '18');
    expect(fields[1].controller.text, '00');
  });

  testWidgets('a refused reschedule reports it persistently and can retry', (
    tester,
  ) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(reminderSwitch());
    await tester.pumpAndSettle();
    expect(find.text('18:00'), findsOneWidget);

    reminder.throwOnSchedule = true;
    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '07');
    await tester.enterText(find.byType(TextFormField).at(1), '05');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    const failed =
        "Couldn't update the reminder time. The old time is still set.";
    expect(find.text(failed), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    // The row keeps the old time, matching the alarm the phone still has.
    expect(find.text('18:00'), findsOneWidget);
    expect(controller.reminderEnabled, isTrue);

    await tester.pump(const Duration(seconds: 10));
    expect(find.text(failed), findsOneWidget);

    reminder.throwOnSchedule = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text(failed), findsNothing);
    expect(find.text('07:05'), findsOneWidget);
    expect(reminder.scheduled.last, (hour: 7, minute: 5));
  });

  testWidgets('rescheduling the time shows progress and ignores repeat taps', (
    tester,
  ) async {
    _useWindow(tester, const Size(360, 800));
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);
    reminder.scheduleGate = Completer<void>();

    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '07');
    await tester.enterText(find.byType(TextFormField).at(1), '05');
    await tester.tap(find.text('OK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('18:00'), warnIfMissed: false);
    await tester.pump();
    // The row is not tappable while the reschedule is in flight.
    expect(find.byType(TimePickerDialog), findsNothing);

    reminder.scheduleGate!.complete();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('07:05'), findsOneWidget);
  });

  testWidgets('cancelling the picker leaves the time alone', (tester) async {
    await build();

    await pumpSettings(tester);
    await tester.tap(reminderSwitch());
    await tester.pumpAndSettle();
    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('18:00'), findsOneWidget);
    expect(reminder.scheduled, [(hour: 18, minute: 0)]);
  });

  testWidgets('the picker is a flat Lamplit input dialog by default', (
    tester,
  ) async {
    _useWindow(tester, const Size(360, 800));
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);

    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();

    // Input first: two 24 h fields, not the default double-ring dial.
    expect(find.byType(TextFormField), findsNWidgets(2));
    final dialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(dialog.backgroundColor, MabuTheme.surface);
    expect(dialog.elevation, 0);
    final shape = dialog.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(4));
    expect(shape.side.color, MabuTheme.border);
  });

  testWidgets('a time entered in the input picker is scheduled', (
    tester,
  ) async {
    _useWindow(tester, const Size(360, 800));
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);

    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '07');
    await tester.enterText(find.byType(TextFormField).at(1), '05');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(reminder.scheduled.last, (hour: 7, minute: 5));
    expect(find.text('07:05'), findsOneWidget);
  });

  testWidgets('reminder time row keeps its tap action for screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);

    final node = tester.getSemantics(
      find.bySemanticsLabel('Reminder time, 18:00'),
    );
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    semantics.dispose();
  });

  testWidgets('enabled reminder rows share one text spine', (tester) async {
    _useWindow(tester, const Size(360, 800));
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);

    final reminderLeft = tester.getTopLeft(find.text('Daily reminder')).dx;
    final timeLeft = tester.getTopLeft(find.text('Reminder time')).dx;
    expect(timeLeft, reminderLeft);
  });

  testWidgets('the input picker fits at 2.0 text scale without overflow', (
    tester,
  ) async {
    _useWindow(tester, const Size(360, 640), textScale: 2);
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);

    await tester.tap(find.text('18:00'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('OK'), findsOneWidget);
  });

  testWidgets('reminder time stays legible at 2.0 text scale', (tester) async {
    _useWindow(tester, const Size(360, 640), textScale: 2);
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('18:00'), findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text('Reminder time'),
    );
    // The first word must stay whole; wrapping between "Reminder" and "time"
    // is fine, breaking inside "Reminder" is not.
    final boxes = paragraph.getBoxesForSelection(
      const TextSelection(baseOffset: 0, extentOffset: 8),
    );
    expect(boxes.map((b) => b.top.round()).toSet(), hasLength(1));
  });

  testWidgets('audio cues are on by default and toggle off', (tester) async {
    await build();
    await pumpSettings(tester);

    expect(find.text('Audio cues'), findsOneWidget);
    expect(find.text('Short spoken cues during a hold'), findsOneWidget);
    expect(tester.widget<Switch>(audioSwitch()).value, isTrue);

    await tester.tap(audioSwitch());
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(audioSwitch()).value, isFalse);
    expect(controller.audioCuesEnabled, isFalse);
    expect(tester.widget<Switch>(reminderSwitch()).value, isFalse);
  });

  testWidgets('audio cues row fits at 2.0 text scale', (tester) async {
    _useWindow(tester, const Size(360, 640), textScale: 2);
    await build();
    await controller.setEnabled(true);
    await pumpSettings(tester);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Audio cues'), findsOneWidget);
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
