import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:vibration/vibration.dart';

import '../theme/tokens.dart';
import 'feedback.dart';

/// The real speaker and motor. The sounds load in the background; until then,
/// and when loading fails, there is no sound.
class PhoneOutput implements FeedbackOutput {
  PhoneOutput() {
    _startSound();
    _startVibration();
  }

  final _soloud = SoLoud.instance;
  final _sounds = <Sound, AudioSource>{};
  AudioSource? _bubbles;
  final _playing = <int, SoundHandle>{};

  @override
  bool canVaryStrength = false;

  Future<void> _startSound() async {
    try {
      // iOS: obeys the silent switch and lets the player's own music go on.
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.ambient,
        ),
      );
      await _soloud.init();
      Future<AudioSource> load(String name) =>
          _soloud.loadAsset('assets/sounds/$name.wav');
      for (final sound in Sound.values) {
        _sounds[sound] = await load(sound.name);
      }
      _bubbles = await load('pump');
    } catch (e) {
      debugPrint('PhoneOutput: no sound: $e');
    }
  }

  Future<void> _startVibration() async {
    try {
      canVaryStrength =
          await Vibration.hasAmplitudeControl() &&
          await Vibration.hasCustomVibrationsSupport();
    } catch (e) {
      debugPrint('PhoneOutput: cannot ask the motor: $e');
    }
  }

  @override
  Future<bool> isSilent() async =>
      // Android plays the app's sound as media, which silent mode lets through.
      defaultTargetPlatform == TargetPlatform.android &&
      await AndroidAudioManager().getRingerMode() != AndroidRingerMode.normal;

  @override
  void play(Sound sound, {double volume = 1, double pitch = 1}) {
    final source = _sounds[sound];
    if (source == null) return;
    _try(() {
      // Paused, so that it does not start before it has its pitch.
      final handle = _soloud.play(source, volume: volume, paused: true);
      _soloud
        ..setRelativePlaySpeed(handle, pitch)
        ..setPause(handle, false);
    });
  }

  @override
  void bubble(int pump, double strength) {
    final source = _bubbles;
    if (source == null) return;
    if (strength == 0) {
      final handle = _playing.remove(pump);
      if (handle == null) return;
      _try(() => _soloud.stop(handle, fadeOut: Sounds.fadeOut));
      return;
    }
    _try(() {
      final handle = _playing[pump] ??= _soloud.play(
        source,
        volume: 0,
        pan: pump == 0 ? -0.3 : 0.3,
        looping: true,
      );
      _soloud
        ..setVolume(handle, strength)
        ..setRelativePlaySpeed(handle, 0.7 + 0.6 * strength);
    });
  }

  @override
  void vibrate(List<int> pattern, List<int> strengths) {
    // Some phones (Xiaomi 13T) drop a vibration while another one plays.
    stopVibration();
    _try(() => Vibration.vibrate(pattern: pattern, intensities: strengths));
  }

  @override
  void stopVibration() {
    // On iOS this would shut the haptic engine down, and starting it again
    // holds up the next press. A beat of the rumble ends by itself there.
    if (defaultTargetPlatform == TargetPlatform.android) {
      _try(Vibration.cancel);
    }
  }

  /// A signal that cannot be played must never stop the game.
  Future<void> _try(FutureOr<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('PhoneOutput: $e');
    }
  }
}
