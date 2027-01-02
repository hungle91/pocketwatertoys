import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/daily.dart';
import 'package:pocketwatertoys/game/lab.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_sim.dart';

final pegs = freeRings.pegs, hoops = freeHoops.hoops;
final lures = freeFishing.lures;
final banks = freeCoins.banks;

/// Stands [fish] on its tail at rest, with its mouth just above [lure]: it
/// sinks past the hook.
void offer(Piece fish, Lure lure) => fish.body
  ..setTransform(
    Vector2(lure.x, lure.y + 0.1 - fishMouth),
    Rot.fromAngle(pi / 2),
  )
  ..linearVelocity = Vector2.zero()
  ..angularVelocity = 0;

/// Stands [coin] on edge at rest, with its lower tip on the slot of [bank].
void stand(Piece coin, Bank bank) => coin.body
  ..setTransform(Vector2(bank.x, bank.y + coinTip), Rot.fromAngle(pi / 2))
  ..linearVelocity = Vector2.zero()
  ..angularVelocity = 0;

void run(TankSim sim, double seconds, {void Function(TankSim sim)? onStep}) {
  for (var i = 0; i < seconds * 60; i++) {
    sim.step(1 / 60);
    onStep?.call(sim);
  }
}

/// A round in progress: three pieces scored on the first target, the rest
/// stirred by one pump.
TankSim midRound(Toy toy) {
  final sim = TankSim(TankConfig.free(toy));
  for (final (i, p) in sim.pieces.take(3).indexed) {
    switch (toy) {
      case Toy.rings:
        p.body.setTransform(
          Vector2(pegs[0].x, pegs[0].base + 0.3 + i * 0.23),
          const Rot.identity(),
        );
      case Toy.hoops:
        p.body.setTransform(
          Vector2(hoops[0].x, hoops[0].y - 1.3 + i * 0.55),
          const Rot.identity(),
        );
      case Toy.fishing:
        offer(p, lures[i]);
      case Toy.coins:
        // One after the other, as the slot is one place.
        stand(p, banks[0]);
        run(sim, 1);
    }
  }
  run(sim, 4);
  sim.press(1);
  run(sim, 1);
  sim.release(1);
  return sim;
}

bool onTarget(Toy toy, Vector2 c) => switch (toy) {
  Toy.rings => pegs.any(
    (p) => (c.x - p.x).abs() < 0.35 && c.y > p.base && c.y < p.top,
  ),
  Toy.hoops => hoops.any(
    (h) => (c.x - h.x).abs() < hoopHalf && c.y < h.y && c.y > h.y - netDepth,
  ),
  // Below the lid, above every lure.
  Toy.fishing => c.y > 8,
  Toy.coins => banks.any(
    (b) =>
        (c.x - b.x).abs() < 0.01 &&
        c.y < b.y - roofRise &&
        c.y > b.y - bankDepth,
  ),
};

TankSim restore(TankSim sim) => TankSim(
  sim.config,
  saved: jsonDecode(jsonEncode(sim.save())) as Map<String, dynamic>,
);

/// A round with a player who presses a pump at random, until it is done or
/// the tank's clock shows [limit] seconds.
TankSim pumpAtRandom(
  TankConfig config,
  int seed, {
  double limit = 3600,
  void Function(bool allDone)? onLand,
  void Function(TankSim sim)? onStep,
}) {
  final rnd = Random(seed);
  final sim = TankSim(config, onLand: onLand);
  while (!sim.done && sim.time < limit) {
    final pump = rnd.nextInt(2);
    sim.press(pump);
    run(sim, 0.2 + rnd.nextDouble() * 1.4, onStep: onStep);
    sim.release(pump);
    run(sim, 0.2 + rnd.nextDouble() * 1.5, onStep: onStep);
  }
  return sim;
}

void main() {
  setUpAll(initializeForge2D);

  for (final toy in Toy.values) {
    test('$toy: pieces rest on the floor until pumped', () {
      final sim = TankSim(TankConfig.free(toy));
      run(sim, 6);
      // Piled up, but below the lowest target.
      expect(sim.pieces.map((p) => p.body.position.y).reduce(max), lessThan(2));
      expect(sim.scored, 0);
      sim.dispose();
    });

    test('$toy: holding a pump lifts a piece, a tap barely moves it', () {
      double peak(double hold) {
        final sim = TankSim(TankConfig.free(toy));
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

  test('a tank can hold three rings, each of its own colour', () {
    var allDone = false;
    final sim = TankSim(
      TankConfig.rings(pegs: pegs, pieceColors: const [0, 1, 2]),
      onLand: (done) => allDone = done,
    );
    expect(sim.pieces.map((p) => p.color), [0, 1, 2]);
    for (final (i, p) in sim.pieces.indexed) {
      p.body.setTransform(
        Vector2(pegs[0].x, pegs[0].base + 0.3 + i * 0.23),
        const Rot.identity(),
      );
    }
    run(sim, 3);
    expect(sim.scored, 3);
    expect(allDone, isTrue);
    sim.dispose();
  });

  for (final (n, peg) in pegs.indexed) {
    test('peg $n holds all ten rings and ends the round', () {
      var allDone = false;
      final sim = TankSim(freeRings, onLand: (done) => allDone = done);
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
    final sim = TankSim(freeRings);
    sim.pieces.first.body.setTransform(
      Vector2(pegs[0].x + 0.15, pegs[0].base + 0.9),
      Rot.fromAngle(1.5708),
    );
    run(sim, 0.3);
    expect(sim.scored, 0);
    sim.dispose();
  });

  test('a ring that counts stays on its peg when another lifts it', () {
    final Peg(:x, :base, :top) = pegs[1];
    final sim = TankSim(freeRings);
    final [counted, lifting, ...] = sim.pieces;
    counted.scored = true;
    counted.body.setTransform(
      Vector2(x + 0.24, top - 0.43),
      const Rot.identity(),
    );
    // On edge beside the peg, below the other one, in water that flows up at
    // 6 m/s.
    lifting.body.setTransform(
      Vector2(x + 0.21, top - 1.12),
      Rot.fromAngle(pi / 2),
    );
    run(
      sim,
      3,
      onStep: (_) => lifting.body.applyForce(
        Vector2(0, normalDrag * 6 * lifting.body.mass),
      ),
    );
    lifting.body.setTransform(Vector2(5.5, 1), const Rot.identity());
    run(sim, 5);
    final at = counted.body.position;
    printOnFailure('$at');
    expect((at.x - x).abs(), lessThan(0.35));
    expect(at.y, inInclusiveRange(base, base + 0.5));
    sim.dispose();
  });

  for (final (n, hoop) in hoops.indexed) {
    test('balls dropped into hoop $n score, up to four', () {
      final sim = TankSim(freeHoops);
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

  for (final toy in [Toy.rings, Toy.hoops]) {
    test('$toy: a scored piece reports when it comes down, not before', () {
      // Scored in mid-fall, and scored while a jet still throws it upwards.
      for (final speed in [0.0, 1.5]) {
        var reports = 0;
        final sim = TankSim(TankConfig.free(toy), onLand: (_) => reports++);
        final (top, bottom) = toy == Toy.rings
            ? (Vector2(pegs[0].x, pegs[0].top), pegs[0].base)
            : (Vector2(hoops[0].x, hoops[0].y), hoops[0].y - netDepth);
        final body = sim.pieces.first.body..setTransform(top, Rot.fromAngle(0));
        while (sim.scored == 0) {
          sim.step(1 / 60);
        }
        body.linearVelocity = Vector2(0, speed);
        for (var i = 0; i < 300 && reports == 0; i++) {
          sim.step(1 / 60);
        }
        // It lies on the foot of the peg or on the bottom of the net.
        expect(body.position.y, lessThan(bottom + 0.35));
        run(sim, 3);
        expect(reports, 1);
        sim.dispose();
      }
    });
  }

  for (final toy in [Toy.rings, Toy.hoops]) {
    test('$toy: pieces that land together report one after the other', () {
      var t = 0.0;
      final reports = <(double, bool)>[];
      final sim = TankSim(
        TankConfig.free(toy),
        onLand: (done) => reports.add((t, done)),
      );
      // Three lie on their target already, so they all score at once.
      for (final (i, p) in sim.pieces.indexed) {
        p.scored = p.landed = i > 2;
      }
      for (final (i, p) in sim.pieces.take(3).indexed) {
        p.body.setTransform(
          toy == Toy.rings
              ? Vector2(pegs[0].x, pegs[0].base + 0.18 + i * 0.22)
              : Vector2(hoops[i].x, hoops[i].y - netDepth + 0.31),
          const Rot.identity(),
        );
      }
      for (; t < 2; t += 1 / 60) {
        sim.step(1 / 60);
      }
      expect(reports.map((r) => r.$2), [false, false, true]);
      for (var i = 1; i < 3; i++) {
        expect(reports[i].$1 - reports[i - 1].$1, closeTo(0.1, 0.02));
      }
      sim.dispose();
    });
  }

  group('a near miss', () {
    late TankSim sim;
    late List<int> nearMisses;

    void start(TankConfig config) {
      nearMisses = [];
      sim = TankSim(config, onNearMiss: nearMisses.add);
      addTearDown(sim.dispose);
    }

    /// Holds [piece] still in place on target [n] for [seconds].
    void hold(Piece piece, int n, double seconds) {
      final (at, angle) = switch (sim.toy) {
        Toy.rings => (
          Vector2(sim.config.pegs[n].x, sim.config.pegs[n].base + 0.5),
          0.0,
        ),
        Toy.hoops => (
          Vector2(sim.config.hoops[n].x, sim.config.hoops[n].y - 1.2),
          0.0,
        ),
        Toy.fishing => (
          Vector2(sim.config.lures[n].x, sim.config.lures[n].y - fishMouth),
          pi / 2,
        ),
        Toy.coins => (
          Vector2(sim.config.banks[n].x, sim.config.banks[n].y + coinTip),
          pi / 2,
        ),
      };
      for (var i = 0; i < (seconds * 60).round(); i++) {
        piece.body
          ..setTransform(at, Rot.fromAngle(angle))
          ..linearVelocity = Vector2.zero()
          ..angularVelocity = 0;
        sim.step(1 / 60);
      }
    }

    /// Takes [piece] to open water below the lid, for [seconds].
    void away(Piece piece, [double seconds = 0.1]) {
      piece.body.setTransform(Vector2(5.6, 8.4), const Rot.identity());
      run(sim, seconds);
    }

    // How long a piece has to stay, as docs/system-design.md, section 4.1, has
    // it.
    const needed = {
      Toy.rings: 0.4,
      Toy.hoops: 0.5,
      Toy.fishing: 0.5,
      Toy.coins: 0.25,
    };
    for (final MapEntry(key: toy, value: time) in needed.entries) {
      test('$toy: is a piece that leaves after half of its time, not one that '
          'leaves sooner or scores', () {
        start(TankConfig.free(toy));
        final last = sim.config.targetCount - 1;
        hold(sim.pieces[0], last, 0.3 * time);
        away(sim.pieces[0]);
        expect(nearMisses, isEmpty);

        hold(sim.pieces[1], last, 0.7 * time);
        expect(nearMisses, isEmpty);
        away(sim.pieces[1]);
        expect(nearMisses, [last]);

        run(sim, 2);
        hold(sim.pieces[2], last, 1.2 * time);
        expect(sim.pieces[2].scored, isTrue);
        run(sim, 3);
        expect(nearMisses, [last]);
      });

      test('$toy: the time in place shows on its target alone', () {
        start(TankConfig.free(toy));
        final last = sim.config.targetCount - 1;
        List<double> held() => [for (var i = 0; i <= last; i++) sim.holdOn(i)];
        expect(held(), everyElement(0));
        for (final share in [0.25, 0.5, 0.75]) {
          hold(sim.pieces.first, last, 0.25 * time);
          expect(held().last, closeTo(share, 0.12));
          expect(held().take(last), everyElement(0));
        }
        away(sim.pieces.first);
        expect(held(), everyElement(0));

        hold(sim.pieces.first, last, 1.2 * time);
        expect(sim.scored, 1);
        expect(held(), everyElement(0));
      });
    }

    test('is told once a second at most', () {
      start(freeFishing);
      for (var i = 0; i < 3; i++) {
        hold(sim.pieces.first, 0, 0.3);
        away(sim.pieces.first, 0.05);
      }
      expect(nearMisses, hasLength(1));
      run(sim, 1);
      hold(sim.pieces.first, 0, 0.3);
      away(sim.pieces.first);
      expect(nearMisses, hasLength(2));
    });

    for (final config in const [
      TankConfig.rings(
        pegs: [Peg(2, 2.4, 4.8, color: 0), Peg(4.1, 4.2, 6.6, color: 1)],
        pieceColors: [0, 0, 1, 1],
      ),
      TankConfig.fishing(
        lures: [Lure(1.2, 5.0, color: 0), Lure(4.8, 5.0, color: 1)],
        pieceColors: [0, 0, 1, 1],
      ),
      TankConfig.coins(
        banks: [Bank(1.8, 6.0, color: 0), Bank(4.2, 6.0, color: 1)],
        pieceColors: [0, 0, 1, 1],
      ),
    ]) {
      test('${config.toy}: is none on a target for another colour', () {
        final time = 0.7 * needed[config.toy]!;
        start(config);
        hold(sim.pieces[0], 1, time);
        expect(sim.holdOn(1), 0);
        away(sim.pieces[0]);
        expect(nearMisses, isEmpty);

        hold(sim.pieces[0], 0, time);
        expect(sim.holdOn(0), greaterThan(0.5));
        away(sim.pieces[0]);
        expect(nearMisses, [0]);
      });
    }

    test('is none for a fish whose hook another fish has just taken', () {
      start(freeFishing);
      final [first, second, ...] = sim.pieces;
      hold(first, 0, 0.1);
      for (var i = 0; i < 27; i++) {
        hold(second, 0, 1 / 60);
        if (!first.scored) offer(first, lures[0]);
      }
      expect(first.scored, isTrue);
      expect(second.scored, isFalse);
      hold(second, 0, 0.1);
      expect(nearMisses, isEmpty);
    });
  });

  group('a hit', () {
    late TankSim sim;
    late Piece ball;
    late List<(bool, double)> hits;
    var landed = 0;
    setUp(() {
      hits = [];
      landed = 0;
      sim = TankSim(
        freeHoops,
        onHit: (onTank, strength) => hits.add((onTank, strength)),
        onLand: (_) => landed++,
      );
      run(sim, 6);
      // The top of a column: nothing falls when it is taken away.
      ball = sim.pieces[6];
      hits.clear();
    });
    tearDown(() => sim.dispose());

    void send(double x, double y, Vector2 speed) => ball.body
      ..setTransform(Vector2(x, y), const Rot.identity())
      ..linearVelocity = speed;

    test('on another piece is told from one on a rim or the floor', () {
      final other = sim.pieces.last.body.position;
      send(other.x, other.y + 1.5, Vector2(0, -2));
      run(sim, 1);
      expect(hits.first.$1, isFalse);

      hits.clear();
      send(hoops[1].x + hoopHalf, hoops[1].y + 1.5, Vector2(0, -2));
      run(sim, 1);
      expect(hits.first.$1, isTrue);

      // A bare stretch of the floor.
      hits.clear();
      send(2.2, 1.7, Vector2(0, -2));
      run(sim, 1);
      expect(hits, isNotEmpty);
      expect(hits.first.$1, isTrue);
    });

    test('is louder when it is harder, and a touch is not reported', () {
      double strength(double speed) {
        hits.clear();
        send(hoops[1].x + hoopHalf, hoops[1].y + 0.5, Vector2(0, -speed));
        run(sim, 0.4);
        return hits.isEmpty ? 0 : hits.first.$2;
      }

      expect(strength(6), 1);
      expect(strength(2), inExclusiveRange(0.2, 0.9));
      send(hoops[1].x + hoopHalf, hoops[1].y + 0.32, Vector2.zero());
      hits.clear();
      run(sim, 0.1);
      expect(hits, isEmpty);
    });

    test('on the glass is not reported', () {
      send(1, 8, Vector2(-5, 0));
      run(sim, 0.5);
      expect(ball.body.position.x, lessThan(1));
      expect(hits, isEmpty);
    });

    test('of a scored piece is left to its landing', () {
      ball.scored = true;
      send(hoops[1].x, hoops[1].y - 0.4, Vector2(0.5, -1));
      run(sim, 2);
      expect(landed, 1);
      expect(hits, isEmpty);
    });
  });

  for (final toy in Toy.values) {
    test('$toy: hits of one kind never crowd', () {
      var t = 0.0;
      final last = <bool, double>{};
      var count = 0;
      final rnd = Random(3);
      final sim = TankSim(
        TankConfig.free(toy),
        onHit: (onTank, strength) {
          count++;
          expect(strength, inInclusiveRange(0.1, 1));
          expect(t - (last[onTank] ?? -1), greaterThan(0.079));
          last[onTank] = t;
        },
      );
      for (; t < 60; t += 1 / 60) {
        if (rnd.nextInt(40) == 0) sim.press(rnd.nextInt(2));
        if (rnd.nextInt(40) == 0) sim.release(rnd.nextInt(2));
        sim.step(1 / 60);
      }
      expect(count, greaterThan(20));
      sim.dispose();
    });
  }

  // Random pumping is the worst player there is. If it always finishes, no
  // piece can end up somewhere the water cannot free it from.
  for (final toy in Toy.values) {
    test('$toy: random pumping always finishes the round', () {
      // Seed 6 wedged a ball between two nets of an earlier free hoops tank. In
      // Ring Toss, a ring that counted was lifted off its peg in the last three.
      for (final seed in [0, 1, 2, 3, 4, 6, 336, 450, 599]) {
        var allDone = false;
        final sim = pumpAtRandom(
          TankConfig.free(toy),
          seed,
          onLand: (done) => allDone = done,
        );
        expect(sim.done, isTrue, reason: 'seed $seed scored ${sim.scored}');
        expect(sim.broken, isFalse);
        run(sim, 5);
        expect(allDone, isTrue, reason: 'seed $seed landed ${sim.landed}');
        for (final p in sim.pieces) {
          final at = p.body.position;
          expect(
            onTarget(toy, at),
            isTrue,
            reason: 'seed $seed left one at $at',
          );
        }
        sim.dispose();
      }
    });
  }

  test('random pumping finishes every challenge', () {
    final stuck = <String>[];
    for (final Challenge(:id, :tank) in challenges) {
      for (var seed = 0; seed < 5; seed++) {
        final sim = pumpAtRandom(tank, seed);
        if (!sim.done) {
          stuck.add('$id, seed $seed: scored ${sim.scored}');
        }
        sim.dispose();
      }
    }
    expect(stuck, isEmpty);
  });

  for (final toy in Toy.values) {
    test('$toy: random pumping finishes every tank of Tank Lab', () {
      final stuck = <String>[];
      var tanks = 0;
      for (final water in LabWater.values) {
        for (var targets = 1; targets <= 3; targets++) {
          for (var pieces = 3; pieces <= 10; pieces++) {
            final setup = (water: water, pieces: pieces, targets: targets);
            if (fitLab(toy, setup) != setup) continue;
            final sim = pumpAtRandom(labTank(toy, setup), tanks++);
            if (!sim.done) stuck.add('$setup scored ${sim.scored}');
            sim.dispose();
          }
        }
      }
      expect(tanks, switch (toy) {
        Toy.rings => 72,
        Toy.hoops => 24,
        Toy.fishing => 36,
        Toy.coins => 54,
      });
      expect(stuck, isEmpty);
    });

    test('$toy: the thicker the water, the longer a piece sinks', () {
      double sinks(LabWater water) {
        final (water: _, :pieces, :targets) = freeLab(toy);
        final sim = TankSim(
          labTank(toy, (water: water, pieces: pieces, targets: targets)),
        );
        final body = sim.pieces.first.body
          ..setTransform(Vector2(1.9, 8.4), const Rot.identity());
        // Beside the targets, and down to above most of them.
        var steps = 0.0;
        while (body.position.y > 7) {
          sim.step(1 / 60);
          steps++;
        }
        sim.dispose();
        return steps;
      }

      final times = LabWater.values.map(sinks).toList();
      expect(times[0], lessThan(times[1] * 0.9));
      expect(times[1], lessThan(times[2] * 0.9));
    });
  }

  // The same player on the tank of each day from 1 January 2027. Free play
  // takes it 312 s on rings, 111 s on hoops, 180 s on fish and 190 s on coins,
  // in the middle of 1000 rounds; a daily tank may take half as long again. It
  // has four hours for a round: beside the middle one of three pegs, where the
  // water is weak, the last ring has stood for more than one hour and then gone
  // on. That was before the water nudged it; since then no round has taken
  // 1500 s.
  const dailyDays = int.fromEnvironment('DAILY_DAYS', defaultValue: 60);
  for (final (toy, median) in [
    (Toy.rings, 468),
    (Toy.hoops, 167),
    (Toy.fishing, 270),
    (Toy.coins, 285),
  ]) {
    test(
      '$toy: random pumping finishes the daily tanks, about as fast as free',
      () {
        final stuck = <String>[], times = <double>[];
        for (var i = 0; i < dailyDays; i++) {
          final day = dayKey(DateTime(2027, 1, 1 + i, 12));
          final sim = pumpAtRandom(
            dailyTank(toy, day).tank,
            day,
            limit: 4 * 3600,
          );
          if (sim.done) {
            times.add(sim.time);
          } else {
            stuck.add('$day scored ${sim.scored} of ${sim.pieces.length}');
          }
          sim.dispose();
        }
        expect(stuck, isEmpty);
        times.sort();
        expect(times[times.length ~/ 2], lessThanOrEqualTo(median));
      },
      timeout: const Timeout(Duration(seconds: 30 + dailyDays)),
    );
  }

  for (final toy in Toy.values) {
    test('$toy: a saved round comes back as it was', () {
      final sim = midRound(toy);
      final copy = restore(sim);
      expect(sim.scored, greaterThanOrEqualTo(3));
      expect(copy.time, sim.time);
      expect(copy.presses, 1);
      for (final (i, p) in sim.pieces.indexed) {
        final q = copy.pieces[i];
        expect(q.body.position, p.body.position);
        expect(q.body.angle, closeTo(p.body.angle, 1e-5));
        expect(q.scored, p.scored);
        expect(q.landed, p.scored);
      }

      // Scored pieces stay on their target.
      run(copy, 3);
      for (final (i, p) in sim.pieces.indexed) {
        if (!p.scored) continue;
        final at = copy.pieces[i].body.position;
        expect(
          at.distanceTo(p.body.position),
          lessThan(0.1),
          reason: 'piece $i',
        );
        expect(onTarget(toy, at), isTrue, reason: 'piece $i');
      }
      sim.dispose();
      copy.dispose();
    });

    test('$toy: the clock waits for a press after a restore or a let-go', () {
      final sim = midRound(toy);
      final copy = restore(sim);
      run(copy, 1);
      expect(copy.time, sim.time);
      copy.press(0);
      run(copy, 0.5);
      expect(copy.time, closeTo(sim.time + 0.5, 0.02));

      copy.letGo();
      final stopped = copy.time;
      run(copy, 1);
      expect(copy.time, stopped);
      expect(copy.pumps.any((p) => p.held), isFalse);
      sim.dispose();
      copy.dispose();
    });
  }

  test('a saved round that does not fit is rejected', () {
    final sim = TankSim(freeHoops);
    addTearDown(sim.dispose);
    final saved = sim.save();
    expect(() => TankSim(freeRings, saved: saved), throwsFormatException);
    expect(() => TankSim(freeHoops, saved: {}), throwsFormatException);

    // Another tank with as many balls: one hoop hangs lower.
    final lower = TankConfig.hoops(
      hoops: [hoops[0], hoops[1], Hoop(hoops[2].x, hoops[2].y - 0.5)],
      pieceColors: freeHoops.pieceColors,
    );
    expect(() => TankSim(lower, saved: saved), throwsFormatException);

    // A round from before rounds kept their tank.
    final old = {...saved}..remove('config');
    expect(() => TankSim(freeHoops, saved: old), throwsFormatException);

    (saved['pieces']! as List).first['x'] = tankW + 50;
    expect(() => TankSim(freeHoops, saved: saved), throwsFormatException);
  });

  test('a ring scores on a peg where the tank has it, and nowhere else', () {
    const peg = Peg(3.0, 3.0, 5.4);
    final sim = TankSim(
      TankConfig.rings(pegs: const [peg], pieceColors: const [0, 1]),
    );
    addTearDown(sim.dispose);
    final [onPeg, onFreePeg] = sim.pieces;
    onPeg.body.setTransform(
      Vector2(peg.x, peg.base + 0.3),
      const Rot.identity(),
    );
    onFreePeg.body.setTransform(
      Vector2(pegs[0].x, pegs[0].base + 0.3),
      const Rot.identity(),
    );
    run(sim, 3);
    expect(onPeg.scored, isTrue);
    expect(onPeg.body.position.y, greaterThan(peg.base));
    // Nothing is left of the peg of the free tank: this ring fell past it.
    expect(onFreePeg.scored, isFalse);
    expect(onFreePeg.body.position.y, lessThan(pegs[0].base));
  });

  test('a ball scores in a hoop where the tank has it, and nowhere else', () {
    const hoop = Hoop(3.0, 5.0);
    final sim = TankSim(
      TankConfig.hoops(hoops: const [hoop], pieceColors: const [0, 1]),
    );
    addTearDown(sim.dispose);
    final [inHoop, inFreeHoop] = sim.pieces;
    inHoop.body.setTransform(
      Vector2(hoop.x, hoop.y - 1.3),
      const Rot.identity(),
    );
    inFreeHoop.body.setTransform(
      Vector2(hoops[0].x, hoops[0].y - 1.3),
      const Rot.identity(),
    );
    run(sim, 3);
    expect(inHoop.scored, isTrue);
    expect(inHoop.body.position.y, greaterThan(hoop.y - netDepth));
    expect(inFreeHoop.scored, isFalse);
    expect(inFreeHoop.body.position.y, lessThan(hoops[0].y - netDepth));
  });

  group('rules:', () {
    final places = {
      Toy.rings: [for (final peg in pegs) Vector2(peg.x, peg.top - 0.4)],
      Toy.hoops: [
        for (final hoop in [hoops[0], hoops[2]]) Vector2(hoop.x, hoop.y - 0.4),
      ],
    };
    final twoLures = [lures[0], lures[2]];
    const twoBanks = [Bank(1.8, 6.0), Bank(4.2, 6.0)];

    /// A tank with two targets, each for the piece colour in [targets] or for
    /// every colour.
    TankConfig tank(Toy toy, List<int?> targets, List<int> pieces) =>
        switch (toy) {
          Toy.rings => TankConfig.rings(
            pegs: [
              for (final (i, peg) in pegs.indexed)
                Peg(peg.x, peg.base, peg.top, color: targets[i]),
            ],
            pieceColors: pieces,
          ),
          Toy.hoops => TankConfig.hoops(
            hoops: [
              for (final (i, at) in [hoops[0], hoops[2]].indexed)
                Hoop(at.x, at.y, color: targets[i]),
            ],
            pieceColors: pieces,
          ),
          Toy.fishing => TankConfig.fishing(
            lures: [
              for (final (i, at) in twoLures.indexed)
                Lure(at.x, at.y, color: targets[i]),
            ],
            pieceColors: pieces,
          ),
          Toy.coins => TankConfig.coins(
            banks: [
              for (final (i, at) in twoBanks.indexed)
                Bank(at.x, at.y, color: targets[i]),
            ],
            pieceColors: pieces,
          ),
        };

    TankConfig balanced(Toy toy, int pieces, int balance) => toy == Toy.rings
        ? TankConfig.rings(
            pegs: pegs,
            pieceColors: List.filled(pieces, 0),
            balance: balance,
          )
        : TankConfig.coins(
            banks: twoBanks,
            pieceColors: List.filled(pieces, 0),
            balance: balance,
          );

    /// Puts piece [n] where it scores on target [target].
    void put(TankSim sim, int n, int target) {
      final piece = sim.pieces[n];
      switch (sim.toy) {
        case Toy.rings || Toy.hoops:
          piece.body.setTransform(
            places[sim.toy]![target],
            const Rot.identity(),
          );
        case Toy.fishing:
          offer(piece, twoLures[target]);
        case Toy.coins:
          stand(piece, twoBanks[target]);
      }
    }

    /// Lets piece [n] go in the mouth of target [target] and waits for it.
    void score(TankSim sim, int n, int target) {
      put(sim, n, target);
      run(sim, 3);
      expect(sim.pieces[n].scored, isTrue, reason: 'piece $n');
    }

    for (final toy in Toy.values) {
      test('$toy: a piece breaks the rule on a target of another colour, '
          'and the round still ends', () {
        var allDone = false;
        final config = tank(toy, [0, 1], [0, 1, 0, 1]);
        expect(config.valid, isTrue);
        final sim = TankSim(config, onLand: (done) => allDone = done);
        addTearDown(sim.dispose);
        score(sim, 0, 0);
        score(sim, 1, 1);
        expect(sim.broken, isFalse);
        score(sim, 2, 1);
        expect(sim.broken, isTrue);

        // A piece on its own colour does not mend it.
        score(sim, 3, 1);
        expect(sim.broken, isTrue);
        expect(sim.done, isTrue);
        expect(allDone, isTrue);
      });

      test('$toy: a target of no colour is for every piece, '
          'also beside a coloured one', () {
        final config = tank(toy, [0, null], [0, 1, 2]);
        expect(config.valid, isTrue);
        final sim = TankSim(config);
        addTearDown(sim.dispose);
        for (var n = 0; n < 3; n++) {
          score(sim, n, 1);
        }
        expect(sim.done, isTrue);
        expect(sim.broken, isFalse);

        final other = TankSim(config);
        addTearDown(other.dispose);
        score(other, 1, 0);
        expect(other.broken, isTrue);
      });
    }

    test('the press after the last one allowed breaks the rule', () {
      final config = TankConfig.rings(
        pegs: pegs,
        pieceColors: const [0, 1, 2],
        pressLimit: 2,
      );
      final sim = TankSim(config);
      addTearDown(sim.dispose);
      sim.press(0);
      sim.press(0); // still held: the same press
      sim.release(0);
      sim.press(1);
      expect(sim.presses, 2);
      expect(sim.broken, isFalse);
      sim.release(1);
      sim.press(1);
      expect(sim.broken, isTrue);

      // Once the round is done a press is not counted, so it breaks nothing.
      final done = TankSim(config);
      addTearDown(done.dispose);
      done
        ..press(0)
        ..release(0)
        ..press(0)
        ..release(0);
      for (final piece in done.pieces) {
        piece.scored = true;
      }
      done.press(0);
      expect(done.broken, isFalse);
    });

    for (final toy in [Toy.rings, Toy.coins]) {
      test('$toy: targets as far apart as the balance keep the rule, '
          'one piece more breaks it', () {
        final sim = TankSim(balanced(toy, 4, 2));
        addTearDown(sim.dispose);
        score(sim, 0, 0);
        score(sim, 1, 0);
        expect(sim.broken, isFalse);
        score(sim, 2, 0);
        expect(sim.broken, isTrue);

        // Three and one: within the balance again, and still broken.
        score(sim, 3, 1);
        expect(sim.broken, isTrue);
        expect(sim.done, isTrue);
      });

      test('$toy: two pieces that score in one step are judged together', () {
        // One piece is on the first target. Judged one by one, a second one
        // there would break a balance of 1 before the one on the other counts.
        for (final first in [0, 1]) {
          final sim = TankSim(balanced(toy, 3, 1));
          addTearDown(sim.dispose);
          score(sim, 2, 0);
          put(sim, 0, first);
          put(sim, 1, 1 - first);
          while (sim.scored == 1) {
            sim.step(1 / 60);
          }
          expect(sim.scored, 3);
          expect(sim.broken, isFalse);
        }
      });
    }

    test('a coin counts for the bank that it went into, also when it leaned '
        'towards another', () {
      const banks = [Bank(3.0, 7.2), Bank(3.8, 5.2)];
      final sim = TankSim(
        const TankConfig.coins(
          banks: banks,
          pieceColors: [0, 0, 0, 0],
          balance: 1,
        ),
      );
      addTearDown(sim.dispose);
      for (final (n, bank) in [(0, 1), (1, 0), (2, 1)]) {
        // At its most lean, the middle of a coin on the lower slot is nearer
        // to the bank beside it.
        sim.pieces[n].body
          ..setTransform(
            Vector2(banks[bank].x - 0.15, banks[bank].y + coinTip),
            Rot.fromAngle(pi / 2 + 0.3),
          )
          ..linearVelocity = Vector2.zero()
          ..angularVelocity = 0;
        run(sim, 3);
        expect(sim.pieces[n].bank, bank);
      }
      expect(sim.broken, isFalse);
    });

    test('a restored coin is in its bank, also with another bank above it', () {
      const banks = [Bank(3.0, 3.6), Bank(3.0, 7.2)];
      final sim = TankSim(
        const TankConfig.coins(banks: banks, pieceColors: [0, 0, 0, 0]),
      );
      addTearDown(sim.dispose);
      for (final (n, bank) in [(0, 0), (1, 1), (2, 1)]) {
        stand(sim.pieces[n], banks[bank]);
        run(sim, 3);
      }
      final copy = restore(sim);
      addTearDown(copy.dispose);
      expect([for (final coin in copy.pieces) coin.bank], [0, 1, 1, -1]);
    });

    test('a saved round keeps whether a rule was broken', () {
      final sim = TankSim(tank(Toy.hoops, [0, 1], [0, 1, 0]));
      addTearDown(sim.dispose);
      score(sim, 0, 0);
      final kept = restore(sim);
      addTearDown(kept.dispose);
      expect(kept.broken, isFalse);

      score(sim, 1, 0);
      expect(sim.broken, isTrue);
      final broken = restore(sim);
      addTearDown(broken.dispose);
      expect(broken.broken, isTrue);
    });

    for (final toy in [Toy.rings, Toy.coins]) {
      test('$toy: a restored round counts the balance on from its scored '
          'pieces', () {
        final sim = TankSim(balanced(toy, 4, 1));
        addTearDown(sim.dispose);
        score(sim, 0, 0);
        final copy = restore(sim);
        addTearDown(copy.dispose);
        // One and two. Without the piece from before, none and two.
        score(copy, 1, 1);
        score(copy, 2, 1);
        expect(copy.broken, isFalse);
        score(copy, 3, 1);
        expect(copy.broken, isTrue);
      });
    }

    test('a round saved before there were rules is still taken', () {
      final sim = midRound(Toy.hoops);
      addTearDown(sim.dispose);
      final old = jsonDecode(jsonEncode(sim.save())) as Map<String, dynamic>;
      expect(old.remove('broken'), isFalse);
      final copy = TankSim(freeHoops, saved: old);
      addTearDown(copy.dispose);
      expect(copy.scored, sim.scored);
      expect(copy.broken, isFalse);
    });
  });

  group('narrow hoops:', () {
    // Beside the middle of the tank, where no narrow hoop may be.
    const hoop = Hoop(2.7, 6.6);

    /// Whether a ball let go just above the rim, [off] to the right of its
    /// middle, ends in the net.
    bool goesIn(double off, {required bool narrow}) {
      final sim = TankSim(
        TankConfig.hoops(
          hoops: const [Hoop(0.8, 5.0), hoop, Hoop(4.6, 5.5)],
          pieceColors: const [0, 1, 2, 3, 0],
          narrow: narrow,
        ),
      );
      final ball = sim.pieces.first;
      ball.body.setTransform(
        Vector2(hoop.x + off, hoop.y + 0.4),
        const Rot.identity(),
      );
      run(sim, 6);
      final scored = ball.scored;
      sim.dispose();
      return scored;
    }

    test('a ball let go over the middle of a narrow hoop scores', () {
      expect(goesIn(0, narrow: true), isTrue);
    });

    test('a ball that a wide rim takes in goes past a narrow one', () {
      // It comes down inside the end of the wide rim, 0.52 from the middle,
      // and outside the end of the narrow one, 0.46.
      expect(goesIn(0.49, narrow: false), isTrue);
      expect(goesIn(0.49, narrow: true), isFalse);
    });

    test('a ball counts only within 0.1 of the rim of its tank', () {
      // No ball in a net is this far from the middle, because the net is in
      // the way. This one is held there, out of the physics: inside the count
      // of a wide hoop and outside that of a narrow one.
      bool counts({required bool narrow}) {
        final sim = TankSim(
          TankConfig.hoops(
            hoops: const [hoop],
            pieceColors: const [0],
            narrow: narrow,
          ),
        );
        final ball = sim.pieces.single;
        ball.body
          ..isEnabled = false
          ..setTransform(
            Vector2(hoop.x + 0.39, hoop.y - 0.9),
            const Rot.identity(),
          );
        run(sim, 1);
        final scored = ball.scored;
        sim.dispose();
        return scored;
      }

      expect(counts(narrow: false), isTrue);
      expect(counts(narrow: true), isFalse);
    });

    // Three hoops with 5 to 8 balls, the middle one as near the middle of the
    // tank as a narrow hoop may be, and two hoops with 3 or 4 balls. A hoop by
    // the glass with a high rim is slow: four hours, as for the daily tanks.
    test('random pumping finishes the round on narrow tanks', () {
      const layouts = [
        [0.8, 2.7, 4.6],
        [1.4, 3.3, 5.2],
        [0.7, 2.5, 4.3],
        [1.7, 3.5, 5.3],
        [2.7, 4.5],
        [1.5, 3.3],
      ];
      final stuck = <String>[];
      for (var n = 0; n < 60; n++) {
        final rnd = Random(n);
        final xs = layouts[n % layouts.length];
        final balls = xs.length == 3 ? 5 + rnd.nextInt(4) : 3 + rnd.nextInt(2);
        // In the middle of the tank a rim is at 6.0 or higher.
        double rim(double x) {
          final low = x > 2.2 && x < 3.8 ? 60 : 46;
          return (low + rnd.nextInt(81 - low)) / 10;
        }

        final tank = TankConfig.hoops(
          hoops: [for (final x in xs) Hoop(x, rim(x))],
          pieceColors: [for (var i = 0; i < balls; i++) i % 4],
          narrow: true,
        );
        expect(tank.valid, isTrue, reason: 'tank $n');
        final sim = pumpAtRandom(tank, n, limit: 4 * 3600);
        if (!sim.done) {
          stuck.add('tank $n scored ${sim.scored} of ${sim.pieces.length}');
        }
        sim.dispose();
      }
      expect(stuck, isEmpty);
    });
  });

  group('fishing:', () {
    late TankSim sim;
    late List<bool> reports;
    setUp(() {
      reports = [];
      sim = TankSim(freeFishing, onLand: reports.add);
    });
    tearDown(() => sim.dispose());

    /// Holds [fish] still, lying with its mouth to the right at ([x], [y]).
    void pin(Piece fish, double x, double y, double seconds) {
      for (var i = 0; i < seconds * 60; i++) {
        fish.body
          ..setTransform(Vector2(x - fishMouth, y), const Rot.identity())
          ..linearVelocity = Vector2.zero()
          ..angularVelocity = 0;
        sim.step(1 / 60);
      }
    }

    test('a fish with its mouth at a lure for half a second is hooked, '
        'pulled up and hangs below the lid', () {
      final fish = sim.pieces.first;
      offer(fish, lures[0]);
      run(sim, 0.4);
      expect(fish.scored, isFalse);
      run(sim, 0.2);
      expect(fish.scored, isTrue);
      expect(fish.lure, 0);
      // On its way up it is not counted yet.
      expect(sim.landed, 0);
      expect(reports, isEmpty);

      run(sim, 2);
      expect(reports, [false]);
      expect(sim.landed, 1);
      final mouth = fish.body.worldPoint(Vector2(fishMouth, 0));
      expect(mouth.y, closeTo(tankH - 0.2, 0.01));
      expect(mouth.y, greaterThan(fish.body.position.y));
      // It stays there, whatever the water does.
      final at = fish.body.position.clone();
      sim.press(0);
      run(sim, 3);
      expect(fish.body.position, at);
    });

    test('only the mouth of a fish takes a lure', () {
      final fish = sim.pieces.first;
      final Lure(:x, :y) = lures[0];
      // Its tail on the lure, then its middle.
      pin(fish, x + 2 * fishMouth, y, 1);
      pin(fish, x + fishMouth, y, 1);
      expect(fish.scored, isFalse);
      pin(fish, x, y, 0.6);
      expect(fish.scored, isTrue);
    });

    test('a fish 0.35 from a lure takes it, one farther away does not', () {
      final Lure(:x, :y) = lures[1];
      pin(sim.pieces[0], x + 0.36, y, 1);
      expect(sim.scored, 0);
      pin(sim.pieces[1], x + 0.34, y, 0.6);
      expect(sim.pieces[1].scored, isTrue);
    });

    test('a lure takes no other fish while it pulls one up', () {
      final first = sim.pieces[0], second = sim.pieces[1];
      final Lure(:x, :y) = lures[2];
      pin(first, x, y, 0.6);
      expect(first.scored, isTrue);
      // The way to the lid takes more than a second from this lure.
      pin(second, x, y, 0.6);
      expect(first.landed, isFalse);
      expect(second.scored, isFalse);

      while (!first.landed) {
        pin(second, x, y, 1 / 60);
      }
      pin(second, x, y, 0.4);
      expect(second.scored, isFalse);
      pin(second, x, y, 0.2);
      expect(second.scored, isTrue);
      expect(second.lure, 2);
    });

    test('a hooked fish is in no other fish\'s way', () {
      final hooked = sim.pieces[0], other = sim.pieces[1];
      offer(hooked, lures[0]);
      run(sim, 3);
      expect(hooked.landed, isTrue);
      final at = hooked.body.position.clone();
      // Let go right on top of it.
      other.body.setTransform(at + Vector2(0, 0.2), Rot.fromAngle(pi / 2));
      run(sim, 3);
      expect(other.body.position.y, lessThan(at.y - 2));
      expect(hooked.body.position, at);
    });

    test('fish that reach the lid together report one after the other', () {
      // Each of these lures is as far from the place of its fish.
      final tank = TankConfig.fishing(
        lures: const [Lure(1.0, 5.0), Lure(3.0, 5.0), Lure(5.0, 5.0)],
        pieceColors: List.filled(6, 0),
      );
      var t = 0.0;
      final times = <double>[];
      final sim = TankSim(tank, onLand: (_) => times.add(t));
      addTearDown(sim.dispose);
      for (final (lure, fish) in [0, 2, 5].indexed) {
        offer(sim.pieces[fish], tank.lures[lure]);
      }
      for (; t < 3; t += 1 / 60) {
        sim.step(1 / 60);
      }
      expect(times, hasLength(3));
      for (var i = 1; i < 3; i++) {
        expect(times[i] - times[i - 1], closeTo(0.1, 0.02));
      }
    });

    test('a round saved while a fish is pulled up comes back with it '
        'below the lid', () {
      final fish = sim.pieces.first;
      offer(fish, lures[2]);
      while (!fish.scored) {
        sim.step(1 / 60);
      }
      run(sim, 0.2);
      expect(fish.landed, isFalse);

      final copy = restore(sim);
      addTearDown(copy.dispose);
      expect(copy.landed, 1);
      expect(copy.pieces.first.body.position.y, greaterThan(8));
      // The lure is free again.
      offer(copy.pieces[1], lures[2]);
      run(copy, 0.6);
      expect(copy.pieces[1].scored, isTrue);
    });

    test('random pumping finishes the round with fewer fish too', () {
      for (var count = 3; count < 6; count++) {
        final tank = TankConfig.fishing(
          lures: lures,
          pieceColors: List.filled(count, 0),
        );
        expect(tank.valid, isTrue);
        for (var seed = 0; seed < 4; seed++) {
          final sim = pumpAtRandom(tank, seed);
          expect(sim.done, isTrue, reason: '$count fish, seed $seed');
          sim.dispose();
        }
      }
    });
  });

  group('the last two pieces:', () {
    /// A round with [left] pieces to go. The others are done and out of the
    /// way, at [place], which says what target they are on.
    TankSim ending(TankConfig config, int left, {Vector2? place}) {
      final sim = TankSim(config);
      addTearDown(sim.dispose);
      for (final piece in sim.pieces.skip(left)) {
        piece
          ..scored = true
          ..landed = true
          ..body.isEnabled = false;
        if (place != null) piece.body.setTransform(place, const Rot.identity());
      }
      return sim;
    }

    /// Holds the first piece still, its mouth or its lower tip [off] beside
    /// the last target.
    void hold(TankSim sim, double seconds, {double off = 0}) {
      final (x, y) = sim.toy == Toy.fishing
          ? (lures.last.x, lures.last.y - fishMouth)
          : (banks.last.x, banks.last.y + coinTip);
      for (var i = 0; i < (seconds * 60).round(); i++) {
        sim.pieces.first.body
          ..setTransform(Vector2(x + off, y), Rot.fromAngle(pi / 2))
          ..linearVelocity = Vector2.zero()
          ..angularVelocity = 0;
        sim.step(1 / 60);
      }
    }

    // Half the time of docs/system-design.md, section 4.1, and 0.05 farther.
    for (final (toy, time, reach) in [
      (Toy.fishing, 0.25, 0.4),
      (Toy.coins, 0.125, 0.35),
    ]) {
      test('$toy: score in half the time, the one before them does not', () {
        for (final (left, scores) in [(3, false), (2, true), (1, true)]) {
          final sim = ending(TankConfig.free(toy), left);
          hold(sim, 0.7 * time);
          expect(sim.pieces.first.scored, isFalse, reason: '$left left');
          hold(sim, 0.6 * time);
          expect(sim.pieces.first.scored, scores, reason: '$left left');
        }
      });

      test('$toy: score from 0.05 farther away', () {
        for (final (left, off, scores) in [
          (3, reach - 0.01, false),
          (2, reach - 0.01, true),
          (2, reach + 0.01, false),
        ]) {
          final sim = ending(TankConfig.free(toy), left);
          hold(sim, 1, off: off);
          expect(
            sim.pieces.first.scored,
            scores,
            reason: '$left left, $off away',
          );
        }
      });
    }

    // The first piece has colour 0, and a third coin in the last bank would
    // break the balance.
    for (final (config, time, reach) in const [
      (
        TankConfig.fishing(
          lures: [Lure(1.2, 5.0), Lure(4.8, 4.0, color: 1)],
          pieceColors: [0, 1, 1, 1],
        ),
        0.25,
        0.4,
      ),
      (
        TankConfig.coins(
          banks: [Bank(1.8, 5.8), Bank(3.8, 5.2, color: 1)],
          pieceColors: [0, 1, 1, 1],
        ),
        0.125,
        0.35,
      ),
      (
        TankConfig.coins(
          banks: [Bank(1.8, 5.8), Bank(3.8, 5.2)],
          pieceColors: [0, 1, 1, 1],
          balance: 2,
        ),
        0.125,
        0.35,
      ),
    ]) {
      test('${config.toy}, balance ${config.balance}: get no help to break a '
          'rule', () {
        TankSim start() {
          final sim = ending(config, 2);
          for (final piece in sim.pieces.skip(2)) {
            piece.bank = 1;
          }
          return sim;
        }

        final near = start();
        hold(near, 1, off: reach - 0.01);
        expect(near.pieces.first.scored, isFalse);

        final sim = start();
        hold(sim, 1.3 * time);
        expect(sim.pieces.first.scored, isFalse);
        hold(sim, time);
        expect(sim.pieces.first.scored, isTrue);
        expect(sim.broken, isTrue);
      });
    }

    test('a target is never more than in place', () {
      final sim = ending(freeFishing, 3);
      hold(sim, 0.4);
      expect(sim.holdOn(2), closeTo(0.8, 0.05));
      // Now it has been there for longer than it has to.
      sim.pieces[1]
        ..scored = true
        ..landed = true;
      expect(sim.holdOn(2), 1);
    });

    /// Lets go of the first piece at rest in still water, above target [n]
    /// and 0.6 to its right. Whether it scores there.
    bool sinksIn(TankSim sim, int n) {
      final (x, top) = sim.toy == Toy.rings
          ? (sim.config.pegs[n].x, sim.config.pegs[n].top)
          : (sim.config.hoops[n].x, sim.config.hoops[n].y);
      final piece = sim.pieces.first;
      piece.body
        ..setTransform(Vector2(x + 0.6, top + 1.4), const Rot.identity())
        ..linearVelocity = Vector2.zero()
        ..angularVelocity = 0;
      run(sim, 5);
      return piece.scored;
    }

    for (final toy in [Toy.rings, Toy.hoops]) {
      test('$toy: the water nudges them to the target below, and not the one '
          'before them', () {
        for (var n = 0; n < TankConfig.free(toy).targetCount; n++) {
          for (final (left, scores) in [(3, false), (2, true), (1, true)]) {
            expect(
              sinksIn(ending(TankConfig.free(toy), left), n),
              scores,
              reason: '$left left, target $n',
            );
          }
        }
      });
    }

    test('the water nudges none to a target of another colour', () {
      const tank = TankConfig.rings(
        pegs: [Peg(1.6, 2.6, 5.0, color: 0), Peg(4.4, 2.6, 5.0, color: 1)],
        pieceColors: [0, 1, 0, 1],
      );
      expect(sinksIn(ending(tank, 2), 0), isTrue);
      expect(sinksIn(ending(tank, 2), 1), isFalse);
    });

    test('the water nudges none to a net that is full', () {
      // The balls that are done lie in the first net. A wide one is good for
      // four, a narrow one for three.
      for (final (narrow, inNet, scores) in [
        (false, 3, true),
        (false, 4, false),
        (true, 2, true),
        (true, 3, false),
      ]) {
        final tank = TankConfig.hoops(
          hoops: const [Hoop(1.4, 5.4), Hoop(4.6, 5.4)],
          pieceColors: List.filled(inNet + 2, 0),
          narrow: narrow,
        );
        final sim = ending(tank, 2, place: Vector2(1.4, 4.2));
        expect(
          sinksIn(sim, 0),
          scores,
          reason: '${narrow ? 'narrow' : 'wide'} with $inNet',
        );
      }
    });

    test('the water nudges none to a peg that would break the balance', () {
      // Two rings on the first peg and none on the other.
      const pegs = [Peg(1.6, 3.0, 5.4), Peg(4.4, 3.0, 5.4)];
      for (final (balance, peg, scores) in [
        (2, 0, false),
        (3, 0, true),
        (2, 1, true),
      ]) {
        final tank = TankConfig.rings(
          pegs: pegs,
          pieceColors: const [0, 1, 2, 3],
          balance: balance,
        );
        final sim = ending(tank, 2, place: Vector2(1.6, 3.5));
        expect(sinksIn(sim, peg), scores, reason: 'balance $balance, peg $peg');
      }
    });

    test('the water nudges one that is between two targets to the nearer', () {
      // Above the rims of two hoops, 0.95 from the first and 0.85 from the
      // second.
      final sim = ending(freeHoops, 2);
      final body = sim.pieces.first.body
        ..setTransform(Vector2(3.95, 6.9), const Rot.identity());
      run(sim, 0.3);
      expect(body.position.x, greaterThan(3.97));
    });

    test('the water nudges none to a place that the other one is about to '
        'take', () {
      // Two are done, one on each peg, and a third is in place on the first.
      final sim = ending(
        const TankConfig.rings(
          pegs: [Peg(1.6, 3.0, 5.4), Peg(4.4, 3.0, 5.4)],
          pieceColors: [0, 1, 2, 3],
          balance: 1,
        ),
        2,
      );
      final [first, second, third, fourth] = sim.pieces;
      third.body.setTransform(Vector2(1.6, 3.3), const Rot.identity());
      fourth.body.setTransform(Vector2(4.4, 3.3), const Rot.identity());
      second.body.setTransform(Vector2(1.6, 3.8), const Rot.identity());
      sim.step(1 / 60);
      first.body.setTransform(Vector2(2.2, 6.8), const Rot.identity());
      run(sim, 0.3);
      expect(second.scored, isFalse);
      expect(first.body.position.x, closeTo(2.2, 0.01));
    });

    test('a restored round goes on with the same help', () {
      for (final (left, scores) in [(3, false), (2, true)]) {
        final copy = restore(ending(freeHoops, left));
        addTearDown(copy.dispose);
        expect(sinksIn(copy, 0), scores, reason: '$left left');
      }
    });
  });

  group('coins:', () {
    late TankSim sim;
    late List<bool> reports;
    setUp(() {
      reports = [];
      sim = TankSim(freeCoins, onLand: reports.add);
    });
    tearDown(() => sim.dispose());

    test('a coin that stands on a slot for a quarter of a second goes in '
        'and lies flat at the bottom of the bank', () {
      final coin = sim.pieces.first;
      stand(coin, banks[0]);
      run(sim, 0.2);
      expect(coin.scored, isFalse);
      run(sim, 0.1);
      expect(coin.scored, isTrue);
      // On its way down it is not counted yet.
      expect(sim.landed, 0);
      expect(reports, isEmpty);

      run(sim, 2);
      expect(reports, [false]);
      expect(sim.landed, 1);
      // The bottom of this bank is at 1.9.
      final at = coin.body.position;
      expect(at.x, closeTo(2.2, 1e-6));
      expect(at.y, closeTo(2.22, 1e-6));
      expect(sin(coin.body.angle).abs(), lessThan(1e-6));
      // It stays there, whatever the water does.
      final was = at.clone();
      sim.press(0);
      run(sim, 3);
      expect(coin.body.position, was);
    });

    /// Holds [coin] still with its lower tip at ([x], [y]), [lean] radians
    /// from standing on edge.
    void pin(
      Piece coin,
      double x,
      double y,
      double seconds, {
      double lean = 0,
    }) {
      final angle = pi / 2 + lean;
      for (var i = 0; i < seconds * 60; i++) {
        coin.body
          ..setTransform(
            Vector2(x + coinTip * cos(angle), y + coinTip * sin(angle)),
            Rot.fromAngle(angle),
          )
          ..linearVelocity = Vector2.zero()
          ..angularVelocity = 0;
        sim.step(1 / 60);
      }
    }

    test('only a coin on its edge goes into a slot', () {
      final coin = sim.pieces.first;
      final Bank(:x, :y) = banks[0];
      // Flat across the ridge, then leaning too far.
      for (var i = 0; i < 60; i++) {
        coin.body
          ..setTransform(Vector2(x, y + coinR), const Rot.identity())
          ..linearVelocity = Vector2.zero()
          ..angularVelocity = 0;
        sim.step(1 / 60);
      }
      pin(coin, x, y, 1, lean: 0.5);
      pin(coin, x, y, 1, lean: -0.5);
      expect(coin.scored, isFalse);
      pin(coin, x, y, 0.3, lean: 0.4);
      expect(coin.scored, isTrue);
    });

    test('a coin with its tip 0.3 from a slot goes in, one farther away '
        'does not', () {
      final Bank(:x, :y) = banks[1];
      pin(sim.pieces[0], x + 0.31, y, 1);
      expect(sim.scored, 0);
      pin(sim.pieces[1], x + 0.29, y, 0.3);
      expect(sim.pieces[1].scored, isTrue);
    });

    test('a coin that leans away from its slot drops into that bank, not '
        'into the one beside it', () {
      final coin = sim.pieces.first;
      final Bank(:x, :y) = banks[0];
      // Its middle is nearer to the bank beside this one, at 3.0.
      pin(coin, x + 0.29, y, 0.3, lean: -0.4);
      expect(coin.scored, isTrue);
      expect(coin.body.position.x, greaterThan(2.6));

      final copy = restore(sim);
      addTearDown(copy.dispose);
      run(sim, 2);
      for (final piece in [coin, copy.pieces.first]) {
        expect(piece.landed, isTrue);
        expect(piece.body.position.x, closeTo(2.2, 1e-6));
        expect(piece.body.position.y, closeTo(2.22, 1e-6));
      }
    });

    test('in still water a coin comes to stand on its edge', () {
      final coin = sim.pieces.first;
      coin.body.setTransform(Vector2(0.6, 8.5), Rot.fromAngle(0.5));
      run(sim, 3);
      expect(sin(coin.body.angle).abs(), greaterThan(0.9));
      // Still on its way down.
      expect(coin.body.position.y, greaterThan(2));
    });

    test('a coin that lies on a roof slides off it', () {
      final coin = sim.pieces.first;
      final Bank(:x, :y) = banks[2];
      coin.body.setTransform(Vector2(x + 0.25, y + 0.2), const Rot.identity());
      run(sim, 8);
      expect(coin.scored, isFalse);
      expect(coin.body.position.y, lessThan(y - bankDepth));
    });

    test('a bank has room for every coin, each flat on the one before', () {
      final bank = banks[1];
      for (final coin in sim.pieces) {
        stand(coin, bank);
        run(sim, 1);
      }
      expect(reports, [...List.filled(7, false), true]);
      // From 0.32 above the bottom, at 5.5, each as thick as a coin higher,
      // and all of them below the eaves, at 6.8.
      for (final (i, coin) in sim.pieces.indexed) {
        final at = coin.body.position;
        expect(at.x, closeTo(3.0, 1e-6));
        expect(at.y, closeTo(5.82 + 0.12 * i, 1e-5));
        expect(at.y + coinR, lessThan(6.8));
      }
    });

    test('a slot takes the next coin while one still drops, and a coin in '
        'a bank is in no other coin\'s way', () {
      final first = sim.pieces[0], second = sim.pieces[1];
      stand(first, banks[0]);
      while (!first.scored) {
        sim.step(1 / 60);
      }
      expect(first.landed, isFalse);
      stand(second, banks[0]);
      run(sim, 0.3);
      expect(second.scored, isTrue);

      run(sim, 2);
      expect(reports, [false, false]);
      expect(first.body.position.y, closeTo(2.22, 1e-5));
      expect(second.body.position.y, closeTo(2.34, 1e-5));
    });

    test('a round saved while a coin drops comes back with it in the bank', () {
      final coin = sim.pieces.first;
      stand(coin, banks[2]);
      while (!coin.scored) {
        sim.step(1 / 60);
      }
      expect(coin.landed, isFalse);

      final copy = restore(sim);
      addTearDown(copy.dispose);
      expect(copy.landed, 1);
      // The bottom of this bank is at 3.5.
      final at = copy.pieces.first.body.position;
      expect(at.x, closeTo(3.8, 1e-6));
      expect(at.y, closeTo(3.82, 1e-5));
      expect(sin(copy.pieces.first.body.angle).abs(), lessThan(1e-6));
      // The next coin lies on it.
      stand(copy.pieces[1], banks[2]);
      run(copy, 2);
      expect(copy.pieces[1].body.position.y, closeTo(3.94, 1e-5));
    });

    test('random pumping finishes the round with fewer coins too', () {
      for (var count = 3; count < 8; count++) {
        final tank = TankConfig.coins(
          banks: banks,
          pieceColors: List.filled(count, 0),
        );
        expect(tank.valid, isTrue);
        for (var seed = 0; seed < 4; seed++) {
          final sim = pumpAtRandom(tank, seed);
          expect(sim.done, isTrue, reason: '$count coins, seed $seed');
          sim.dispose();
        }
      }
    });
  });

  test('presses after the last piece has scored are not counted', () {
    final sim = TankSim(freeRings);
    addTearDown(sim.dispose);
    sim.press(0);
    sim.release(0);
    for (final piece in sim.pieces) {
      piece.scored = true;
    }
    sim.press(0);
    expect(sim.pumps[0].held, isTrue);
    expect(sim.presses, 1);
  });

  test('a held pump pushes until its air is gone, and says so once', () {
    var empty = 0;
    final sim = TankSim(freeRings, onEmpty: () => empty++);
    addTearDown(sim.dispose);
    expect(sim.push, 0);

    sim.press(0);
    run(sim, 1);
    expect(sim.push, 1);
    expect(empty, 0);

    // The air lasts 1.6 s. The jet dies down after that, but nothing drives it.
    run(sim, 0.7);
    expect(empty, 1);
    expect(sim.push, 0);
    expect(sim.pumps[0].jet, greaterThan(0));
    run(sim, 1);
    expect(empty, 1);

    // The other pump still has air; letting go ends its push at once.
    sim.press(1);
    sim.step(1 / 60);
    expect(sim.push, greaterThan(0));
    sim.release(1);
    expect(sim.push, 0);
  });
}
