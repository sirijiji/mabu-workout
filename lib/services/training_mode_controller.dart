import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the first page is in free hold or level guidance.
enum TrainingMode { free, guided }

/// Persists the first-page training mode and chosen level. A missing
/// preference means free hold, so existing users are never interrupted.
class TrainingModeController extends ChangeNotifier {
  static const _kMode = 'training_mode';
  static const _kLevel = 'guided_level';

  TrainingModeController({this.prefs}) {
    final storedLevel = prefs?.getInt(_kLevel);
    final validLevel =
        storedLevel != null && storedLevel >= 1 && storedLevel <= 5
        ? storedLevel
        : null;
    _guidedLevel = validLevel;
    _mode = prefs?.getString(_kMode) == 'guided' && validLevel != null
        ? TrainingMode.guided
        : TrainingMode.free;
  }

  final SharedPreferences? prefs;
  late TrainingMode _mode;
  late int? _guidedLevel;

  TrainingMode get mode => _mode;
  bool get isGuided => _mode == TrainingMode.guided;
  int? get guidedLevel => _guidedLevel;

  Future<void> setFree() async {
    if (_mode == TrainingMode.free) return;
    _mode = TrainingMode.free;
    await prefs?.setString(_kMode, 'free');
    notifyListeners();
  }

  Future<void> setGuidedLevel(int number) async {
    if (number < 1 || number > 5) {
      throw ArgumentError.value(number, 'number', 'must be between 1 and 5');
    }
    _mode = TrainingMode.guided;
    _guidedLevel = number;
    await prefs?.setString(_kMode, 'guided');
    await prefs?.setInt(_kLevel, number);
    notifyListeners();
  }
}
