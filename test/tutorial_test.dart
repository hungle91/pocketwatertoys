import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:pocketwatertoys/app/tutorial_game.dart';
import 'package:pocketwatertoys/game/tank_sim.dart';

void main() {
  setUpAll(initializeForge2D);

  late TankSim sim;
  late Lesson lesson;

  setUp(() {
    sim = TankSim(TutorialGame.tank);
    lesson = Lesson(sim);
  });
  tearDown(() => sim.dispose());

  void run(double seconds) {
    for (var i = 0; i < seconds * 60; i++) {
      sim.step(1 / 60);
      lesson.update(1 / 60);
    }
  }

  test('the tutorial tank is valid', () {
    expect(TutorialGame.tank.valid, isTrue);
  });

  for (final pump in [0, 1]) {
    test('holding pump $pump until it is empty passes the first step', () {
      run(1);
      expect(lesson.hint, TutorialHint.hold);
      expect(lesson.pump, 0);

      // A short press is not enough, but the hint follows the thumb.
      sim.press(pump);
      run(0.5);
      expect(lesson.pump, pump);
      sim.release(pump);
      run(2);
      expect(lesson.hint, TutorialHint.hold);

      sim.press(pump);
      run(1.7);
      expect(lesson.hint, TutorialHint.holdDone);
      expect(lesson.pump, pump);

      // The praise stays long enough to be read.
      run(0.7);
      expect(lesson.hint, TutorialHint.holdDone);
      run(0.5);
      expect(lesson.hint, TutorialHint.release);
      expect(lesson.pump, pump);
    });
  }

  /// Empties [pump], which leads to the second step.
  void empty(int pump) {
    sim.press(pump);
    run(2.8);
    expect(lesson.hint, TutorialHint.release);
  }

  /// Empties [pump] and lets it refill, which leads to the third step.
  void refill(int pump) {
    empty(pump);
    sim.release(pump);
    run(2.4);
    expect(lesson.hint, TutorialHint.stir);
  }

  test('letting go until the pump is full passes the second step', () {
    empty(1);
    run(3);
    expect(lesson.hint, TutorialHint.release);

    sim.release(1);
    run(1);
    expect(lesson.hint, TutorialHint.release);
    run(0.3);
    expect(lesson.hint, TutorialHint.releaseDone);
    run(1.1);
    expect(lesson.hint, TutorialHint.stir);
  });

  for (final pump in [0, 1]) {
    test('a swirl of pump $pump has to be calmed with the other one', () {
      refill(pump);

      sim.press(pump);
      run(0.9);
      expect(lesson.hint, TutorialHint.counter);
      expect(lesson.pump, 1 - pump);
      sim.release(pump);
      run(0.3);
      expect(lesson.hint, TutorialHint.counter);

      sim.press(1 - pump);
      run(0.1);
      expect(lesson.hint, TutorialHint.counter);
      run(0.8);
      expect(lesson.hint, TutorialHint.counterDone);
      run(1.1);
      expect(lesson.hint, TutorialHint.aim);
      expect(lesson.pump, isNull);
    });
  }

  test('a swirl that calms by itself has to be made again', () {
    refill(0);
    sim.press(0);
    run(0.9);
    sim.release(0);
    expect(lesson.hint, TutorialHint.counter);
    run(6);
    expect(lesson.hint, TutorialHint.stir);
    expect(lesson.pump, 0);
  });
}
