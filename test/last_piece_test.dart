import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';

import 'sim_test.dart' show pumpAtRandom;

void main() {
  setUpAll(initializeForge2D);

  // The last piece may take a quarter of a round. A hundred rounds tell its
  // share within a few hundredths only, so they may come to 0.3; a thousand
  // tell it within about one.
  const rounds = int.fromEnvironment('ROUNDS', defaultValue: 100);
  for (final toy in Toy.values) {
    test('$toy: the last piece takes about a quarter of a round at most', () {
      var last = 0.0, total = 0.0;
      for (var seed = 0; seed < rounds; seed++) {
        var before = 0.0;
        final sim = pumpAtRandom(
          TankConfig.free(toy),
          seed,
          onStep: (sim) {
            if (sim.pieces.length - sim.scored > 1) before = sim.time;
          },
        );
        expect(sim.done, isTrue, reason: 'seed $seed scored ${sim.scored}');
        last += sim.time - before;
        total += sim.time;
        sim.dispose();
      }
      printOnFailure('${last / total} of ${total / rounds} s');
      expect(last / total, lessThanOrEqualTo(rounds < 1000 ? 0.3 : 0.25));
    }, timeout: const Timeout(Duration(seconds: 30 + rounds)));
  }
}
