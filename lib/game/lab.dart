import 'dart:math' as math;

import 'tank_config.dart';

/// The water of a tank of Tank Lab. The names are storage keys.
enum LabWater {
  thin(thinnestDrag),
  normal(normalDrag),
  thick(thickestDrag);

  const LabWater(this.drag);
  final double drag;
}

/// What the player sets in Tank Lab: the water, and how many pieces and
/// targets there are.
typedef LabSetup = ({LabWater water, int pieces, int targets});

/// The setup that gives the tank of free play.
LabSetup freeLab(Toy toy) {
  final TankConfig(:pieceCount, :targetCount) = TankConfig.free(toy);
  return (water: LabWater.normal, pieces: pieceCount, targets: targetCount);
}

/// The tank of [setup]. Only a setup that [fitLab] returned is sure to give a
/// valid one.
TankConfig labTank(Toy toy, LabSetup setup) {
  final (:water, :pieces, :targets) = setup;
  return switch (toy) {
    Toy.rings => TankConfig.rings(
      pegs: switch (targets) {
        1 => const [Peg(2.0, 4.0, 6.4)],
        2 => freeRings.pegs,
        3 => const [Peg(1.3, 4.4, 6.8), Peg(3.0, 2.6, 5.0), Peg(4.7, 4.4, 6.8)],
        _ => const [],
      },
      pieceColors: [for (var i = 0; i < pieces; i++) i % 5],
      waterDrag: water.drag,
    ),
    Toy.hoops => TankConfig.hoops(
      hoops: switch (targets) {
        2 => const [Hoop(1.2, 5.0), Hoop(4.8, 5.0)],
        3 => freeHoops.hoops,
        _ => const [],
      },
      pieceColors: [for (var i = 0; i < pieces; i++) i % 4],
      waterDrag: water.drag,
    ),
    Toy.fishing => TankConfig.fishing(
      lures: switch (targets) {
        1 => const [Lure(3.0, 7.0)],
        2 => const [Lure(1.2, 5.0), Lure(4.8, 5.0)],
        3 => freeFishing.lures,
        _ => const [],
      },
      pieceColors: [for (var i = 0; i < pieces; i++) i % 4],
      waterDrag: water.drag,
    ),
    Toy.coins => TankConfig.coins(
      banks: switch (targets) {
        1 => const [Bank(3.0, 6.8)],
        2 => const [Bank(1.8, 5.8), Bank(4.2, 5.8)],
        3 => freeCoins.banks,
        _ => const [],
      },
      pieceColors: [for (var i = 0; i < pieces; i++) i % 4],
      waterDrag: water.drag,
    ),
  };
}

/// [setup] with as many of its pieces as its targets can take, or null when it
/// gives no valid tank even so. Never more than ten: the frame budget
/// (docs/system-design.md, section 4.4).
LabSetup? fitLab(Toy toy, LabSetup setup) {
  final (:water, :pieces, :targets) = setup;
  for (var count = math.min(pieces, 10); count > 0; count--) {
    final fit = (water: water, pieces: count, targets: targets);
    if (labTank(toy, fit).valid) return fit;
  }
  return null;
}
