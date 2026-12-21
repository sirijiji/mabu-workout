import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/services/training_mode_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('defaults to free training with no stored preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = TrainingModeController(prefs: prefs);

    expect(controller.mode, TrainingMode.free);
    expect(controller.isGuided, isFalse);
    expect(controller.guidedLevel, isNull);
  });

  test(
    'choosing a level sets guided mode and persists across restarts',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = TrainingModeController(prefs: prefs);

      await controller.setGuidedLevel(2);

      expect(controller.mode, TrainingMode.guided);
      expect(controller.isGuided, isTrue);
      expect(controller.guidedLevel, 2);
      expect(prefs.getString('training_mode'), 'guided');
      expect(prefs.getInt('guided_level'), 2);

      final restored = TrainingModeController(prefs: prefs);
      expect(restored.mode, TrainingMode.guided);
      expect(restored.guidedLevel, 2);
    },
  );

  test('switching to free persists and remembers the chosen level', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = TrainingModeController(prefs: prefs);

    await controller.setGuidedLevel(3);
    await controller.setFree();

    expect(controller.mode, TrainingMode.free);
    expect(controller.isGuided, isFalse);
    expect(controller.guidedLevel, 3);
    expect(prefs.getString('training_mode'), 'free');

    final restored = TrainingModeController(prefs: prefs);
    expect(restored.mode, TrainingMode.free);
    expect(restored.guidedLevel, 3);
  });

  test('invalid stored guided prefs fall back to free training', () async {
    SharedPreferences.setMockInitialValues({
      'training_mode': 'guided',
      'guided_level': 99,
    });
    final prefs = await SharedPreferences.getInstance();
    final controller = TrainingModeController(prefs: prefs);

    expect(controller.mode, TrainingMode.free);
    expect(controller.guidedLevel, isNull);
  });

  test('rejects a level outside one through five', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = TrainingModeController(prefs: prefs);

    await expectLater(controller.setGuidedLevel(0), throwsArgumentError);
    await expectLater(controller.setGuidedLevel(6), throwsArgumentError);
    expect(controller.mode, TrainingMode.free);
  });

  test('notifies listeners when the mode changes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = TrainingModeController(prefs: prefs);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.setGuidedLevel(1);
    await controller.setGuidedLevel(4);
    await controller.setFree();

    expect(notifications, 3);
  });
}
