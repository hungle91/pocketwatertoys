import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/game/medals.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/theme/tokens.dart';

void main() {
  test('the number on each medal stands out', () {
    for (final color in AppColors.medals) {
      final ink = AppColors.ink.computeLuminance();
      expect(
        (color.computeLuminance() + 0.05) / (ink + 0.05),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  for (final (toy, gold, silver, bronze) in [
    (Toy.rings, 100, 130, 200),
    (Toy.hoops, 45, 60, 95),
    (Toy.fishing, 55, 75, 115),
    (Toy.coins, 50, 70, 100),
  ]) {
    test('${toy.name}: a medal is earned up to its most presses', () {
      for (final (presses, medal) in [
        (1, Medal.gold),
        (gold - 1, Medal.gold),
        (gold, Medal.gold),
        (gold + 1, Medal.silver),
        (silver - 1, Medal.silver),
        (silver, Medal.silver),
        (silver + 1, Medal.bronze),
        (bronze - 1, Medal.bronze),
        (bronze, Medal.bronze),
        (bronze + 1, null),
      ]) {
        expect(medalFor(toy, presses), medal, reason: '$presses presses');
      }
    });
  }
}
