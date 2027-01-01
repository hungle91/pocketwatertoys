import 'package:pocketwatertoys/services/feedback.dart';

/// Records what [Feedback] plays instead of using the speaker and the motor.
class FakeOutput implements FeedbackOutput {
  FakeOutput({this.canVaryStrength = true, this.silent = false});

  @override
  bool canVaryStrength;

  bool silent;

  final sounds = <Sound>[];

  /// The sounds of pieces that hit something, with their volume.
  final hits = <(Sound, double)>[];

  /// How high each score sounded; 1 is the file as it is.
  final scorePitches = <double>[];

  /// Vibrations so far, each as (milliseconds, strength) beats.
  final beats = <List<(int, int)>>[];

  /// How strong the bubbles of each pump sound right now.
  final bubbling = [0.0, 0.0];
  int stops = 0;

  @override
  Future<bool> isSilent() async => silent;

  @override
  void play(Sound sound, {double volume = 1, double pitch = 1}) {
    if (sound == Sound.pieceHit || sound == Sound.targetHit) {
      hits.add((sound, volume));
      return;
    }
    sounds.add(sound);
    if (sound == Sound.score) scorePitches.add(pitch);
  }

  @override
  void bubble(int pump, double strength) => bubbling[pump] = strength;

  @override
  void vibrate(List<int> pattern, List<int> strengths) => beats.add([
    for (final (i, ms) in pattern.indexed)
      if (strengths[i] > 0) (ms, strengths[i]),
  ]);

  @override
  void stopVibration() => stops++;
}
