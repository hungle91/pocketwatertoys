import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../theme/tokens.dart';
import 'store.dart';

/// The one-off sounds; each is the file `assets/sounds/<name>.wav`.
enum Sound { pumpEmpty, score, done, locked, pieceHit, targetHit, nearMiss }

/// The speaker and the vibration motor.
abstract interface class FeedbackOutput {
  /// Whether the motor can do more than on and off.
  bool get canVaryStrength;

  /// Whether the phone is set to silent and does not mute the app by itself.
  Future<bool> isSilent();

  /// [pitch] is 1 for the file as it is, 2 for an octave above it.
  void play(Sound sound, {double volume = 1, double pitch = 1});

  /// The running bubble sound of [pump]; [strength] is 0 (off) to 1.
  void bubble(int pump, double strength);

  /// On Android this ends the vibration that is playing, on iOS both play.
  /// See [Haptics] for the format.
  void vibrate(List<int> pattern, List<int> strengths);

  void stopVibration();
}

/// Every sound and vibration of the app goes through here. The signals are the
/// `feedback.*` tokens of docs/design-system.md, section 8.
class Feedback {
  Feedback(this._store, this._output) {
    AppLifecycleListener(onResume: _readSilent, onInactive: stopPump);
    _readSilent();
  }

  final Store _store;
  final FeedbackOutput _output;

  // No sound until the first answer: a silent phone must not make any.
  bool _silent = true;

  /// False from [stopPump] to the next press.
  bool _pumping = false;

  /// The vibration that plays now is the rumble of a held pump.
  bool _rumbling = false;

  /// Seconds until the rumble may send its next beat.
  double _rumbleWait = 0;

  bool get _audible => _store.settings.sound && !_silent;

  Future<void> _readSilent() async {
    try {
      _silent = await _output.isSilent();
    } catch (e) {
      debugPrint('Feedback: cannot read the silent mode: $e');
    }
  }

  void press() {
    _readSilent();
    _pumping = true;
    if (!_output.canVaryStrength) _vibrate(Haptics.pumpPress);
  }

  /// To be called every frame, [dt] seconds after the last one. [jets] is the
  /// jet of each pump and [push] the strongest one a thumb drives right now,
  /// all from 0 to 1.
  void pump(double dt, {required List<double> jets, required double push}) {
    if (!_pumping) return;
    for (final (i, jet) in jets.indexed) {
      _output.bubble(i, _audible ? jet : 0);
    }
    _rumbleWait -= dt;
    if (push == 0) {
      _stopRumble();
    } else if (_output.canVaryStrength && _rumbleWait <= 0) {
      const min = Haptics.pumpMin, max = Haptics.pumpMax;
      _vibrate((
        const [0, Haptics.pumpBeatMs],
        [0, (min + (max - min) * push).round()],
      ));
      _rumbleWait = Haptics.pumpBeatEvery;
      _rumbling = true;
    }
  }

  /// Silences the pumps at once. They stay silent until the next press.
  void stopPump() {
    _pumping = false;
    _stopRumble();
    _output.bubble(0, 0);
    _output.bubble(1, 0);
  }

  void _stopRumble() {
    if (!_rumbling) return;
    _output.stopVibration();
    _rumbling = false;
    _rumbleWait = 0;
  }

  void pumpEmpty() => _signal(Haptics.pumpEmpty, Sound.pumpEmpty);

  /// [share] is how much of the round is done, from 0 to 1.
  void score([double share = 0]) => _signal(
    Haptics.score,
    Sound.score,
    math.pow(Sounds.scoreRise, share).toDouble(),
  );

  void done() => _signal(Haptics.done, Sound.done);
  void tap() => _signal(Haptics.tap);
  void locked() => _signal(Haptics.locked, Sound.locked);

  /// Two pieces met, or a piece met a part of the tank ([onTank]). Not felt: a
  /// rumble or the beat of a score would be lost in it. [strength] is from 0
  /// to 1.
  void hit(bool onTank, double strength) {
    if (!_audible) return;
    _output.play(onTank ? Sound.targetHit : Sound.pieceHit, volume: strength);
  }

  /// A piece left a target just before it scored. Not felt, as [hit] is not:
  /// it mostly happens while a pump is held.
  void nearMiss() {
    if (_audible) _output.play(Sound.nearMiss);
  }

  void _signal((List<int>, List<int>) beats, [Sound? sound, double pitch = 1]) {
    _vibrate(beats);
    if (sound != null && _audible) _output.play(sound, pitch: pitch);
  }

  void _vibrate((List<int>, List<int>) beats) {
    if (!_store.settings.haptics) return;
    final (steps, strengths) = beats;
    _output.vibrate(steps, strengths);
    _rumbleWait = steps.fold(0, (sum, ms) => sum + ms) / 1000;
    _rumbling = false;
  }
}
