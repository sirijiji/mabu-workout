import 'package:flutter/services.dart';

/// Short spoken moments during a hold. Names double as bundled clip names.
enum AudioCue {
  hold('hold'),
  halfway('halfway'),
  tenSeconds('ten_seconds'),
  targetReached('target_reached'),
  newRecord('new_record'),
  restOver('rest_over');

  const AudioCue(this.assetName);

  final String assetName;
}

/// Injectable player so widget tests can record cues without a platform.
abstract interface class AudioCuePlayer {
  Future<void> play(AudioCue cue);
}

/// Plays bundled cues through the Android SoundPool channel. Every failure is
/// swallowed: a missing cue must never interrupt or drift a hold.
class AudioCueServiceImpl implements AudioCuePlayer {
  AudioCueServiceImpl({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const channelName = 'com.mabu.workout/audio_cues';
  final MethodChannel _channel;

  @override
  Future<void> play(AudioCue cue) async {
    try {
      await _channel.invokeMethod<bool>('play', {'cue': cue.assetName});
    } catch (_) {
      // Audio is optional and best effort.
    }
  }
}
