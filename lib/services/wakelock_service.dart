import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen awake during a hold. Injectable so widget tests never
/// touch the platform channel.
abstract class WakelockService {
  Future<void> enable();
  Future<void> disable();
}

class WakelockServiceImpl implements WakelockService {
  @override
  Future<void> enable() => WakelockPlus.enable();

  @override
  Future<void> disable() => WakelockPlus.disable();
}
