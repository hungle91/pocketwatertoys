import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/services/feedback.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_output.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Store store;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
  });

  Future<Feedback> on(FakeOutput output) async {
    final feedback = Feedback(store, output);
    await pumpEventQueue();
    return feedback;
  }

  // The table in docs/design-system.md, section 8.
  final signals = <String, (void Function(Feedback), List<(int, int)>, Sound?)>{
    'pumpEmpty': ((f) => f.pumpEmpty(), [(30, 120)], Sound.pumpEmpty),
    'score': ((f) => f.score(), [(40, 170)], Sound.score),
    'done': ((f) => f.done(), [(80, 255), (80, 255)], Sound.done),
    'tap': ((f) => f.tap(), [(15, 60)], null),
    'locked': ((f) => f.locked(), [(20, 90), (20, 90)], Sound.locked),
  };
  for (final MapEntry(key: name, value: (send, beats, sound))
      in signals.entries) {
    test('$name vibrates and sounds, each unless it is switched off', () async {
      final output = FakeOutput();
      final feedback = await on(output);
      final sounds = [?sound];

      send(feedback);
      expect(output.beats, [beats]);
      expect(output.sounds, sounds);

      store.settings = store.settings.copyWith(sound: false);
      send(feedback);
      expect(output.beats, [beats, beats]);
      expect(output.sounds, sounds);

      store.settings = store.settings.copyWith(sound: true, haptics: false);
      send(feedback);
      expect(output.beats, [beats, beats]);
      expect(output.sounds, [...sounds, ...sounds]);
    });
  }

  test('a hit is as loud as it is hard, and never vibrates', () async {
    final output = FakeOutput();
    final feedback = await on(output);
    feedback.hit(false, 0.2);
    feedback.hit(true, 1);
    expect(output.hits, [(Sound.pieceHit, 0.2), (Sound.targetHit, 1.0)]);
    expect(output.beats, isEmpty);

    store.settings = store.settings.copyWith(sound: false);
    feedback.hit(true, 1);
    expect(output.hits, hasLength(2));
  });

  test('a score sounds higher the more of the round is done', () async {
    final output = FakeOutput();
    final feedback = await on(output);
    feedback.score();
    for (var landed = 1; landed < 8; landed++) {
      feedback.score(landed / 8);
    }
    final pitches = output.scorePitches;
    expect(pitches.first, 1);
    for (var i = 1; i < pitches.length; i++) {
      // At least a semitone, or nobody would hear it.
      expect(pitches[i] / pitches[i - 1], greaterThan(1.059));
    }
    // An octave: more would turn the knock into a tick.
    expect(pitches.last, lessThan(2));
    expect(output.beats.toSet().map((b) => b.single).toSet(), {(40, 170)});
  });

  test('a near miss is heard and never felt', () async {
    final output = FakeOutput();
    final feedback = await on(output);
    feedback.nearMiss();
    expect(output.sounds, [Sound.nearMiss]);
    expect(output.beats, isEmpty);

    store.settings = store.settings.copyWith(sound: false);
    feedback.nearMiss();
    expect(output.sounds, hasLength(1));
  });

  test('a phone set to silent vibrates but makes no sound', () async {
    final output = FakeOutput(silent: true);
    final feedback = await on(output);
    feedback.score();
    expect(output.sounds, isEmpty);
    expect(output.beats, hasLength(1));
  });

  test('silent mode is read again on return and at each press', () async {
    final output = FakeOutput();
    final feedback = await on(output);
    final binding = TestWidgetsFlutterBinding.instance;

    output.silent = true;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpEventQueue();
    feedback.score();
    expect(output.sounds, isEmpty);

    output.silent = false;
    feedback.press();
    await pumpEventQueue();
    feedback.score();
    expect(output.sounds, [Sound.score]);
  });

  group('a held pump', () {
    /// Frames of 1/60 s with the left pump at [jet].
    void hold(Feedback feedback, double seconds, double jet, {double? push}) {
      for (var i = 0; i < (seconds * 60).round(); i++) {
        feedback.pump(1 / 60, jets: [jet, 0], push: push ?? jet);
      }
    }

    test('rumbles as strong as its jet, about ten beats a second', () async {
      final output = FakeOutput();
      final feedback = await on(output)
        ..press();
      hold(feedback, 1, 0.5);
      expect(output.beats.length, inInclusiveRange(9, 11));
      expect(output.beats.expand((b) => b).map((b) => b.$2).toSet(), {65});

      hold(feedback, 0.5, 0.001);
      expect(output.beats.last.single.$2, 30);
      hold(feedback, 0.5, 1);
      expect(output.beats.last.single.$2, 100);
    });

    test('stops rumbling once when it is let go or empty', () async {
      final output = FakeOutput();
      final feedback = await on(output)
        ..press();
      hold(feedback, 0.5, 1);
      final beats = output.beats.length;
      hold(feedback, 0.5, 0.8, push: 0);
      expect(output.beats, hasLength(beats));
      expect(output.stops, 1);
    });

    test('does not cut off the beat of a scored piece', () async {
      final output = FakeOutput();
      final feedback = await on(output)
        ..press();
      hold(feedback, 0.5, 1);
      feedback.score();
      hold(feedback, 0.034, 1);
      expect(output.beats.last, [(40, 170)]);
      hold(feedback, 0.1, 1);
      expect(output.beats.last.single.$2, 100);

      feedback.score();
      hold(feedback, 0.1, 0.8, push: 0);
      expect(output.beats.last, [(40, 170)]);
      expect(output.stops, 0);
    });

    test('gives one beat per press on a phone without strength', () async {
      final output = FakeOutput(canVaryStrength: false);
      final feedback = await on(output)
        ..press();
      hold(feedback, 1, 1);
      expect(output.beats, hasLength(1));
      expect(output.beats.single.single.$1, 30);
      feedback.press();
      expect(output.beats, hasLength(2));
    });

    test('bubbles with the jet of each pump', () async {
      final output = FakeOutput();
      final feedback = await on(output)
        ..press();
      feedback.pump(1 / 60, jets: [0.3, 0.9], push: 0.9);
      expect(output.bubbling, [0.3, 0.9]);

      store.settings = store.settings.copyWith(sound: false);
      feedback.pump(1 / 60, jets: [0.3, 0.9], push: 0.9);
      expect(output.bubbling, [0, 0]);
    });

    test('does not rumble with vibration switched off', () async {
      final output = FakeOutput();
      store.settings = store.settings.copyWith(haptics: false);
      final feedback = await on(output)
        ..press();
      hold(feedback, 1, 1);
      expect(output.beats, isEmpty);
      expect(output.bubbling, [1, 0]);
    });

    test('goes quiet with the app, until the next press', () async {
      final binding = TestWidgetsFlutterBinding.instance;
      final output = FakeOutput();
      final feedback = await on(output)
        ..press();
      hold(feedback, 0.5, 1);
      final beats = output.beats.length;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      expect(output.bubbling, [0, 0]);
      expect(output.stops, 1);

      // The jets take a moment to die down and must not start it again.
      hold(feedback, 0.5, 0.5);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      hold(feedback, 0.5, 0.5);
      expect(output.bubbling, [0, 0]);
      expect(output.beats, hasLength(beats));

      feedback.press();
      hold(feedback, 0.5, 0.5);
      expect(output.bubbling, [0.5, 0]);
      expect(output.beats.length, greaterThan(beats));
    });
  });
}
