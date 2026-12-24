import 'dart:math';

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
      // Piled up, but below the lowest target.
      expect(sim.pieces.map((p) => p.body.position.y).reduce(max), lessThan(2));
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

  for (final (n, peg) in pegs.indexed) {
    test('peg $n holds all ten rings and ends the round', () {
      var allDone = false;
      final sim = TankSim(Toy.rings, onScore: (done) => allDone = done);
      expect(sim.pieces.length, 10);
      for (final (i, p) in sim.pieces.indexed) {
        p.body.setTransform(
          Vector2(peg.x, peg.base + 0.3 + i * 0.23),
          const Rot.identity(),
        );
      }
      run(sim, 6);
      expect(sim.scored, 10);
      expect(allDone, isTrue);
      // Scored rings stay on the peg even under a full jet.
      sim.press(0);
      run(sim, 1.5);
      expect(
        sim.pieces.every((p) => (p.body.position.x - peg.x).abs() < 0.3),
        isTrue,
      );
      sim.dispose();
    });
  }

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

  for (final (n, hoop) in hoops.indexed) {
    test('balls dropped into hoop $n score, up to four', () {
      final sim = TankSim(Toy.hoops);
      expect(sim.pieces.length, 8);
      for (final (i, p) in sim.pieces.take(5).indexed) {
        p.body.setTransform(
          Vector2(hoop.x + (i.isEven ? 0.05 : -0.05), hoop.y - 1.3 + i * 0.55),
          const Rot.identity(),
        );
      }
      run(sim, 8);
      expect(sim.scored, 4);
      sim.dispose();
    });
  }

  // Random pumping is the worst player there is. If it always finishes, no
  // piece can end up somewhere the water cannot free it from.
  for (final toy in Toy.values) {
    test('$toy: random pumping always finishes the round', () {
      for (var seed = 0; seed < 5; seed++) {
        final rnd = Random(seed);
        final sim = TankSim(toy);
        while (!sim.done && sim.time < 3600) {
          final pump = rnd.nextInt(2);
          sim.press(pump);
          run(sim, 0.2 + rnd.nextDouble() * 1.4);
          sim.release(pump);
          run(sim, 0.2 + rnd.nextDouble() * 1.5);
        }
        expect(sim.done, isTrue, reason: 'seed $seed scored ${sim.scored}');
        sim.dispose();
      }
    });
  }
}
