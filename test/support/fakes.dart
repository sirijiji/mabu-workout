import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/services/audio_cue_service.dart';
import 'package:mabu_workout/services/reminder_service.dart';
import 'package:mabu_workout/services/settings_controller.dart';
import 'package:mabu_workout/services/wakelock_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Recording fake — lets tests assert scheduling without the plugin.
class FakeReminderService implements ReminderService {
  bool grant = true;
  bool throwOnSchedule = false;
  bool throwOnPermission = false;
  bool throwOnCancel = false;
  Completer<void>? permissionGate;
  Completer<void>? scheduleGate;
  Completer<void>? cancelGate;
  final List<({int hour, int minute})> scheduled = [];
  int cancelCalls = 0;
  int permissionRequests = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (permissionGate != null) await permissionGate!.future;
    if (throwOnPermission) throw Exception('permission channel broken');
    return grant;
  }

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    if (scheduleGate != null) await scheduleGate!.future;
    if (throwOnSchedule) throw Exception('plugin unavailable');
    scheduled.add((hour: hour, minute: minute));
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
    if (cancelGate != null) await cancelGate!.future;
    if (throwOnCancel) throw Exception('plugin unavailable');
  }
}

/// Recording wakelock fake; [failFirstEnable] makes the first call fail.
class FakeWakelock implements WakelockService {
  int enabledCalls = 0;
  int disabledCalls = 0;
  bool failFirstEnable = false;

  @override
  Future<void> enable() async {
    enabledCalls++;
    if (failFirstEnable) {
      failFirstEnable = false;
      throw Exception('wakelock unavailable');
    }
  }

  @override
  Future<void> disable() async => disabledCalls++;
}

/// Recording audio cue fake; [throwOnPlay] proves timing survives failures.
class FakeAudioCuePlayer implements AudioCuePlayer {
  final List<AudioCue> played = [];
  bool throwOnPlay = false;

  @override
  Future<void> play(AudioCue cue) async {
    played.add(cue);
    if (throwOnPlay) throw Exception('audio unavailable');
  }
}

/// Compact-window test surface (360x640). The default 800x600 test surface is
/// expanded width and gets the tablet rail, not the phone bottom bar.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Mutable clock the test advances explicitly — flutter_test fakes timers but
/// not `DateTime.now()`, so time must enter widgets through injection.
class FakeClock {
  FakeClock([DateTime? start]) : now = start ?? DateTime(2026, 11, 16, 7, 30);

  DateTime now;

  void advance(Duration d) => now = now.add(d);
}

/// SettingsController over empty mock prefs and a granting fake.
Future<({SettingsController controller, FakeReminderService reminder})>
makeTestController({bool grant = true}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final reminder = FakeReminderService()..grant = grant;
  final controller = SettingsController(reminder: reminder, prefs: prefs);
  return (controller: controller, reminder: reminder);
}
