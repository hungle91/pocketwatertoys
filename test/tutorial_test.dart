import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:pocketwatertoys/app/tutorial.dart';
import 'package:pocketwatertoys/sim.dart';

void main() {
  setUpAll(initializeForge2D);

  late TankSim sim;
  late Lesson lesson;

  setUp(() {
    sim = TankSim(Toy.rings, pieceCount: 3);
    lesson = Lesson(sim);
  });
  tearDown(() => sim.dispose());

  void run(double seconds) {
    for (var i = 0; i < seconds * 60; i++) {
      lesson.update();
      sim.step(1 / 60);
    }
    lesson.update();
  }

  for (final pump in [0, 1]) {
    test('holding pump $pump until it is empty passes the first step', () {
      run(1);
      expect(lesson.step, TutorialStep.hold);
      expect(lesson.pump, 0);

      // A short press is not enough, but the hint follows the thumb.
      sim.press(pump);
      run(0.5);
      expect(lesson.pump, pump);
      sim.release(pump);
      run(2);
      expect(lesson.step, TutorialStep.hold);

      sim.press(pump);
      run(1.7);
      expect(lesson.step, TutorialStep.release);
      expect(lesson.pump, pump);
    });
  }

  /// Empties [pump], which leaves the lesson in the second step.
  void empty(int pump) {
    sim.press(pump);
    run(1.7);
    expect(lesson.step, TutorialStep.release);
  }

  test('letting go until the pump is full passes the second step', () {
    empty(1);
    run(3);
    expect(lesson.step, TutorialStep.release);

    sim.release(1);
    run(1);
    expect(lesson.step, TutorialStep.release);
    run(0.3);
    expect(lesson.step, TutorialStep.counter);
  });

  for (final pump in [0, 1]) {
    test('pressing against the swirl of pump $pump passes the third step', () {
      empty(pump);
      sim.release(pump);
      run(1.3);
      expect(lesson.step, TutorialStep.counter);
      expect(lesson.pump, 1 - pump);

      // More of the same swirl is not an answer to it.
      sim.press(pump);
      run(0.5);
      sim.release(pump);
      run(0.2);
      expect(lesson.step, TutorialStep.counter);
      expect(lesson.pump, 1 - pump);

      sim.press(1 - pump);
      run(0.1);
      expect(lesson.step, TutorialStep.aim);
      expect(lesson.pump, isNull);
    });
  }

  test('calm water has to be stirred before it can be calmed', () {
    empty(0);
    sim.release(0);
    run(12);
    expect(lesson.step, TutorialStep.counter);
    expect(lesson.pump, 0);

    sim.press(1);
    run(0.5);
    expect(lesson.step, TutorialStep.counter);
    expect(lesson.pump, 0);
    sim.press(0);
    run(0.1);
    expect(lesson.step, TutorialStep.aim);
  });

  test('a thumb that was already down does not pass the third step', () {
    empty(0);
    sim.release(0);
    run(1.1);
    sim.press(1);
    run(0.2);
    expect(lesson.step, TutorialStep.counter);
    expect(lesson.pump, 1);

    sim.release(1);
    run(0.1);
    sim.press(1);
    run(0.1);
    expect(lesson.step, TutorialStep.aim);
  });
}
