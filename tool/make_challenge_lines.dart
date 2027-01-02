// Finds presses that earn three stars on each challenge, for
// test/challenges_test.dart to play back.
//
//   flutter test tool/make_challenge_lines.dart
//
// With DAILY_DAYS it checks instead that three stars can be earned on each
// daily tank of that many days from 2027 on, and writes nothing.
//
//   flutter test tool/make_challenge_lines.dart --dart-define=DAILY_DAYS=3653
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show initializeForge2D;
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/daily.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_sim.dart';

/// Holds a pump and lets go of it, both for a number of steps of 1/60 s.
typedef Press = (int pump, int hold, int rest);

final linesFile = File('test/challenge_lines.json');

void play(TankSim sim, Iterable<Press> line) {
  void run(int steps) {
    for (var i = 0; i < steps; i++) {
      sim.step(1 / 60);
    }
  }

  for (final (pump, hold, rest) in line) {
    sim.press(pump);
    run(hold);
    sim.release(pump);
    run(rest);
  }
}

/// Presses at random until a piece scores, and takes back what breaks the rule
/// or needs too many presses. Of a few such tries it goes on from the one with
/// the fewest presses for each piece. Null when no try gets any further.
List<Press>? _search(RuledTank ruled, int seed) {
  final rnd = Random(seed);
  final line = <Press>[];
  for (var scored = 0; scored < ruled.tank.pieceCount;) {
    List<Press>? best;
    var bestCost = double.infinity, bestScored = scored;
    for (var tries = 0, good = 0; tries < 48 && good < 4; tries++) {
      final sim = TankSim(ruled.tank);
      play(sim, line);
      final more = <Press>[];
      while (!sim.broken && sim.scored == scored && sim.presses < ruled.goal) {
        // The presses of `pumpAtRandom` in test/sim_test.dart.
        more.add((rnd.nextInt(2), 12 + rnd.nextInt(85), 12 + rnd.nextInt(91)));
        play(sim, [more.last]);
      }
      if (!sim.broken && sim.scored > scored) {
        good++;
        final cost = more.length / (sim.scored - scored);
        if (cost < bestCost) {
          bestCost = cost;
          bestScored = sim.scored;
          best = more;
        }
      }
      sim.dispose();
    }
    if (best == null) return null;
    line.addAll(best);
    scored = bestScored;
  }
  return line;
}

const _dailyDays = int.fromEnvironment('DAILY_DAYS');

/// The daily tanks without three stars in any of 200 searches: each [shards]th
/// day, from [shard] on.
Future<List<String>> _withoutLine(int shard, int shards) async {
  await initializeForge2D();
  final missing = <String>[];
  for (var i = shard; i < _dailyDays; i += shards) {
    final day = dayKey(DateTime(2027, 1, 1 + i, 12));
    for (final toy in Toy.values.where((toy) => !toy.freeOnly)) {
      final ruled = dailyTank(toy, day);
      if (!Iterable.generate(200).any((seed) => _search(ruled, seed) != null)) {
        missing.add('${toy.name}.$day');
      }
    }
  }
  return missing;
}

void main() {
  if (_dailyDays > 0) {
    test('three stars can be earned on the daily tanks', () async {
      final shards = max(1, Platform.numberOfProcessors - 2);
      final missing = await Future.wait([
        for (var shard = 0; shard < shards; shard++)
          Isolate.run(() => _withoutLine(shard, shards)),
      ]);
      expect(missing.expand((days) => days), isEmpty);
    }, timeout: Timeout.none);
    return;
  }

  test('finds the lines', () async {
    await initializeForge2D();
    final rows = <String>[];
    for (final challenge in challenges) {
      List<Press>? line;
      for (var seed = 0; line == null && seed < 20; seed++) {
        line = _search(challenge, seed);
      }
      if (line == null) fail('${challenge.id}: no line within its goal');
      final presses = [
        for (final (pump, hold, rest) in line) [pump, hold, rest],
      ];
      rows.add('"${challenge.id}": ${jsonEncode(presses)}');
    }
    linesFile.writeAsStringSync('{\n${rows.join(',\n')}\n}\n');
  }, timeout: Timeout.none);
}
