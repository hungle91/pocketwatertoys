import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_sim.dart';

/// Ninety seconds of random pumping, as a hash of where every piece was after
/// every step, with the swirl and the clock.
String trace(TankConfig config, int seed) {
  final rnd = Random(seed);
  final sim = TankSim(config);
  final bytes = ByteData(8);
  var hash = 0xcbf29ce484222325;
  void mix(double value) {
    bytes.setFloat64(0, value);
    for (var i = 0; i < 8; i++) {
      hash = (hash ^ bytes.getUint8(i)) * 0x100000001b3;
    }
  }

  for (var step = 0; step < 60 * 90; step++) {
    if (rnd.nextInt(40) == 0) sim.press(rnd.nextInt(2));
    if (rnd.nextInt(40) == 0) sim.release(rnd.nextInt(2));
    sim.step(1 / 60);
    for (final p in sim.pieces) {
      mix(p.body.position.x);
      mix(p.body.position.y);
      mix(p.body.angle);
    }
    mix(sim.swirl);
    mix(sim.time);
  }
  sim.dispose();
  return hash.toRadixString(16);
}

void main() {
  setUpAll(initializeForge2D);

  // What the water and the pieces did before a change, to the last bit. Only a
  // change that means to alter how a toy feels may replace these hashes. They
  // come from the development Mac: a new Flutter or Xcode can change them too.
  final threeRings = TankConfig.rings(
    pegs: freeRings.pegs,
    pieceColors: const [0, 1, 2],
  );
  for (final (config, seed, hash) in [
    (freeRings, 0, '338b0f04d5733f08'),
    (freeRings, 1, '-4afd12a6b5c68f98'),
    (freeRings, 2, '-39f24eba8a814f33'),
    (freeHoops, 0, '-7cd802f06e36aeab'),
    (freeHoops, 1, 'b0fba5291cbe0de'),
    (freeHoops, 2, '502651e6dabed12e'),
    (threeRings, 7, '1f7c358b6eaca3a8'),
    (freeFishing, 0, '-6b1d034c71645de7'),
    (freeFishing, 1, '-26d4dc5067e5dacb'),
    (freeCoins, 0, '187202c37cdf9de9'),
    (freeCoins, 1, '7f91da4e17b6080f'),
  ]) {
    test('${config.toy.name}, seed $seed: a round runs as it did before', () {
      expect(trace(config, seed), hash);
    });
  }
}
