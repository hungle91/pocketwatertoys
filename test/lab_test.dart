import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/game/lab.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/theme/tokens.dart';

/// Every setup that the buttons of Tank Lab lead to, from the free tank on.
Set<LabSetup> reachable(Toy toy) {
  final seen = {freeLab(toy)}, open = [freeLab(toy)];
  while (open.isNotEmpty) {
    final (:water, :pieces, :targets) = open.removeLast();
    for (final next in [
      for (final other in LabWater.values)
        (water: other, pieces: pieces, targets: targets),
      for (final step in [-1, 1]) ...[
        (water: water, pieces: pieces + step, targets: targets),
        (water: water, pieces: pieces, targets: targets + step),
      ],
    ]) {
      final fit = fitLab(toy, next);
      if (fit != null && seen.add(fit)) open.add(fit);
    }
  }
  return seen;
}

void main() {
  test('it starts from the tank of free play', () {
    for (final toy in Toy.values) {
      expect(
        labTank(toy, freeLab(toy)).toJson(),
        TankConfig.free(toy).toJson(),
      );
    }
  });

  // 3 waters, and 3 to 10 rings on 1 to 3 pegs; 3 or 4 balls for 2 hoops, or
  // 3 to 8 for 3; 3 to 6 fish for 1 to 3 hooks; 3 to 8 coins for 1 to 3 banks.
  for (final (toy, count) in [
    (Toy.rings, 72),
    (Toy.hoops, 24),
    (Toy.fishing, 36),
    (Toy.coins, 54),
  ]) {
    test('$toy: each of the $count tanks is what was set, and valid', () {
      final setups = reachable(toy);
      expect(setups, hasLength(count));
      for (final setup in setups) {
        final tank = labTank(toy, setup);
        expect(tank.valid, isTrue, reason: '$setup');
        expect(tank.toy, toy);
        expect(tank.pieceCount, setup.pieces);
        expect(tank.pieceCount, lessThanOrEqualTo(10));
        expect(tank.targetCount, setup.targets);
        expect(tank.waterDrag, setup.water.drag);
        expect(
          tank.pieceColors,
          everyElement(inExclusiveRange(-1, AppColors.pieces.length)),
        );
      }
    });
  }

  test('fewer hoops take the balls that no longer fit with them', () {
    const water = LabWater.thick;
    expect(fitLab(Toy.hoops, (water: water, pieces: 8, targets: 2)), (
      water: water,
      pieces: 4,
      targets: 2,
    ));
  });

  test('numbers that no button leads to give no tank, or the nearest', () {
    const water = LabWater.normal;
    for (final toy in Toy.values) {
      for (final (pieces, targets) in [
        (2, 3),
        (0, 3),
        (-1, 3),
        (5, 0),
        (5, 4),
      ]) {
        expect(
          fitLab(toy, (water: water, pieces: pieces, targets: targets)),
          isNull,
          reason: '$toy: $pieces pieces, $targets targets',
        );
      }
    }
    // A damaged number must not fill the memory either.
    expect(
      fitLab(Toy.rings, (water: water, pieces: 1 << 50, targets: 3))!.pieces,
      10,
    );
  });
}
