import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:pocketwatertoys/sim.dart';

void run(TankSim sim, double seconds) {
  for (var i = 0; i < seconds * 60; i++) {
    sim.step(1 / 60);
  }
}

void main() {
  setUpAll(initializeForge2D);

  for (final toy in Toy.values) {
    test('$toy: pieces rest on the floor until pumped', () {
      final sim = TankSim(toy);
      run(sim, 6);
      expect(sim.pieces.every((p) => p.body.position.y < 1.2), isTrue);
      expect(sim.scored, 0);
      sim.dispose();
    });

    test('$toy: holding a pump lifts a piece, a tap barely moves it', () {
      double peak(double hold) {
        final sim = TankSim(toy);
        run(sim, 4);
        var top = 0.0;
        sim.press(0);
        for (var i = 0; i < 300; i++) {
          if (i == (hold * 60).round()) sim.release(0);
          sim.step(1 / 60);
          for (final p in sim.pieces) {
            if (p.body.position.y > top) top = p.body.position.y;
          }
        }
        sim.dispose();
        return top;
      }

      final tap = peak(0.1), hold = peak(1.2);
      printOnFailure('tap $tap hold $hold');
      expect(tap, lessThan(2.5));
      expect(hold, greaterThan(5));
    });
  }

  test('a ring dropped flat over a peg scores and ends the round', () {
    var allDone = false;
    final sim = TankSim(Toy.rings, onScore: (done) => allDone = done);
    for (final (i, p) in sim.pieces.indexed) {
      p.body.setTransform(
        Vector2(pegs[0].x, pegs[0].top + 0.5 + i * 0.5),
        const Rot.identity(),
      );
    }
    run(sim, 6);
    expect(sim.scored, 3);
    expect(allDone, isTrue);
    // Scored rings stay on the peg even under a full jet.
    sim.press(0);
    run(sim, 1.5);
    expect(
      sim.pieces.every((p) => (p.body.position.x - pegs[0].x).abs() < 0.3),
      isTrue,
    );
    sim.dispose();
  });

  test('a ring standing on edge beside a peg does not score', () {
    final sim = TankSim(Toy.rings);
    sim.pieces.first.body.setTransform(
      Vector2(pegs[0].x + 0.15, pegs[0].base + 0.9),
      Rot.fromAngle(1.5708),
    );
    run(sim, 0.3);
    expect(sim.scored, 0);
    sim.dispose();
  });

  test('balls dropped into the hoop score', () {
    final sim = TankSim(Toy.hoops);
    for (final (i, p) in sim.pieces.indexed) {
      p.body.setTransform(
        Vector2(hoopX, hoopY + 0.5 + i * 0.7),
        const Rot.identity(),
      );
    }
    run(sim, 8);
    expect(sim.scored, 3);
    sim.dispose();
  });
}
