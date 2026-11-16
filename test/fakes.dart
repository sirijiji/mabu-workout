import 'package:mabu_workout/services/reminder_service.dart';
import 'package:mabu_workout/services/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Recording fake — lets tests assert scheduling without the plugin.
class FakeReminderService implements ReminderService {
  bool grant = true;
  final List<({int hour, int minute})> scheduled = [];
  int cancelCalls = 0;

  @override
  Future<bool> requestPermission() async => grant;

  @override
  Future<void> scheduleDaily(int hour, int minute) async {
    scheduled.add((hour: hour, minute: minute));
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }
}

/// SettingsController over empty mock prefs and a granting fake.
Future<({SettingsController controller, FakeReminderService reminder})>
    makeTestController() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final reminder = FakeReminderService();
  final controller = SettingsController(reminder: reminder, prefs: prefs);
  return (controller: controller, reminder: reminder);
}
