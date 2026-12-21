import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/services/audio_cue_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.mabu.workout/audio_cues');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('cue names match the bundled clip names', () {
    expect(AudioCue.values.map((cue) => cue.assetName), [
      'hold',
      'halfway',
      'ten_seconds',
      'target_reached',
      'new_record',
      'rest_over',
    ]);
  });

  test('play sends the cue name over the audio channel', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return true;
    });

    await AudioCueServiceImpl().play(AudioCue.tenSeconds);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'play');
    expect(calls.single.arguments, {'cue': 'ten_seconds'});
  });

  test('a channel failure is swallowed', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'missing');
    });

    await expectLater(AudioCueServiceImpl().play(AudioCue.hold), completes);
  });
}
