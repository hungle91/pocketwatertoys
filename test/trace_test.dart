import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:pocketwatertoys/game/tank_sim.dart';

/// Ninety seconds of random pumping, as a hash of where every piece was after
/// every step, with the swirl and the clock.
String trace(Toy toy, int seed, {int? pieceCount}) {
  final rnd = Random(seed);
  final sim = TankSim(toy, pieceCount: pieceCount);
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
  for (final (toy, seed, pieceCount, hash) in const [
    (Toy.rings, 0, null, '338b0f04d5733f08'),
    (Toy.rings, 1, null, '-4afd12a6b5c68f98'),
    (Toy.rings, 2, null, '-39f24eba8a814f33'),
    (Toy.hoops, 0, null, '2a1381994e502bdc'),
    (Toy.hoops, 1, null, '35426422975c3b4a'),
    (Toy.hoops, 2, null, '-c51a92e88cce6f2'),
    (Toy.rings, 7, 3, '1686dc70f98a9259'),
  ]) {
    test('${toy.name}, seed $seed: a round runs as it did before', () {
      expect(trace(toy, seed, pieceCount: pieceCount), hash);
    });
  }
}
