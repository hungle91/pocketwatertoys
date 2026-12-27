import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/game/tank_config.dart';

TankConfig rings(List<Peg> pegs, {int count = 10}) =>
    TankConfig.rings(pegs: pegs, pieceColors: List.filled(count, 0));

TankConfig hoops(List<Hoop> hoops, {int count = 8}) =>
    TankConfig.hoops(hoops: hoops, pieceColors: List.filled(count, 0));

void main() {
  test('the free tanks are valid', () {
    expect(freeRings.valid, isTrue);
    expect(freeHoops.valid, isTrue);
  });

  const peg = Peg(3.0, 3.0, 5.4);
  const left = Hoop(1.2, 5.0), middle = Hoop(3.0, 6.6), right = Hoop(4.8, 5.5);

  // A tank that keeps the rule, and one that breaks it by one number.
  for (final (rule, kept, broken) in [
    (
      '3 rings or more',
      rings(const [peg], count: 3),
      rings(const [peg], count: 2),
    ),
    ('10 rings or fewer', rings(const [peg]), rings(const [peg], count: 11)),
    ('a peg', rings(const [peg]), rings(const [])),
    (
      '3 balls or more',
      hoops(const [left, right], count: 3),
      hoops(const [left, right], count: 2),
    ),
    (
      '8 balls or fewer',
      hoops(const [left, middle, right]),
      hoops(const [left, middle, right], count: 9),
    ),
    (
      'its pegs on the 0.1 m grid',
      rings(const [peg]),
      rings(const [Peg(3.05, 3.0, 5.4)]),
    ),
    (
      'its hoops on the 0.1 m grid',
      hoops(const [left, middle, right]),
      hoops(const [left, Hoop(3.0, 6.65), right]),
    ),
    (
      'only numbers for places',
      rings(const [peg]),
      rings(const [Peg(double.nan, 3.0, 5.4)]),
    ),
    (
      'pegs 1.0 tall for 3 rings',
      rings(const [Peg(3.0, 3.0, 4.0)], count: 3),
      rings(const [Peg(3.0, 3.0, 3.9)], count: 3),
    ),
    (
      'pegs 2.4 tall for 10 rings',
      rings(const [peg]),
      rings(const [Peg(3.0, 3.0, 5.3)]),
    ),
    (
      'no peg taller than 2.4',
      rings(const [peg], count: 3),
      rings(const [Peg(3.0, 3.0, 5.5)], count: 3),
    ),
    (
      'no peg left of 1.0',
      rings(const [Peg(1.0, 3.0, 5.4)]),
      rings(const [Peg(0.9, 3.0, 5.4)]),
    ),
    (
      'no peg right of 5.0',
      rings(const [Peg(5.0, 3.0, 5.4)]),
      rings(const [Peg(5.1, 3.0, 5.4)]),
    ),
    (
      'a peg at 1.6 but none at 1.7',
      rings(const [Peg(1.6, 3.0, 5.4)]),
      rings(const [Peg(1.7, 3.0, 5.4)]),
    ),
    (
      'a peg at 1.8 but none at 1.7',
      rings(const [Peg(1.8, 3.0, 5.4)]),
      rings(const [Peg(1.7, 3.0, 5.4)]),
    ),
    (
      'a peg at 4.2 but none at 4.3',
      rings(const [Peg(4.2, 3.0, 5.4)]),
      rings(const [Peg(4.3, 3.0, 5.4)]),
    ),
    (
      'a peg at 4.4 but none at 4.3',
      rings(const [Peg(4.4, 3.0, 5.4)]),
      rings(const [Peg(4.3, 3.0, 5.4)]),
    ),
    (
      'no peg base below 2.4',
      rings(const [Peg(3.0, 2.4, 4.8)]),
      rings(const [Peg(3.0, 2.3, 4.7)]),
    ),
    (
      'no peg base above 5.0',
      rings(const [Peg(3.0, 5.0, 7.4)]),
      rings(const [Peg(3.0, 5.1, 7.5)]),
    ),
    (
      'level pegs 2.2 apart',
      rings(const [Peg(1.3, 3.0, 5.4), Peg(3.5, 3.0, 5.4)]),
      rings(const [Peg(1.3, 3.0, 5.4), Peg(3.4, 3.0, 5.4)]),
    ),
    (
      'pegs 1.7 apart only with bases 1.6 apart',
      rings(const [Peg(1.3, 2.6, 5.0), Peg(3.0, 4.2, 6.6)]),
      rings(const [Peg(1.3, 2.6, 5.0), Peg(3.0, 4.1, 6.5)]),
    ),
    (
      'no pegs closer than 1.7',
      rings(const [Peg(1.3, 2.6, 5.0), Peg(3.0, 4.2, 6.6)]),
      rings(const [Peg(1.3, 2.6, 5.0), Peg(2.9, 4.2, 6.6)]),
    ),
    (
      'room for 4 balls more than it has',
      hoops(const [left, right], count: 4),
      hoops(const [left, right], count: 5),
    ),
    (
      'no hoop at 0.6',
      hoops(const [Hoop(0.7, 5.0), middle, right]),
      hoops(const [Hoop(0.6, 5.0), middle, right]),
    ),
    (
      'no hoop at 1.0',
      hoops(const [Hoop(0.9, 5.0), middle, right]),
      hoops(const [Hoop(1.0, 5.0), middle, right]),
    ),
    (
      'no hoop at 1.1',
      hoops(const [left, middle, right]),
      hoops(const [Hoop(1.1, 5.0), middle, right]),
    ),
    (
      'no hoop at 4.9',
      hoops(const [left, middle, right]),
      hoops(const [left, middle, Hoop(4.9, 5.5)]),
    ),
    (
      'no hoop at 5.0',
      hoops(const [left, middle, Hoop(5.1, 5.5)]),
      hoops(const [left, middle, Hoop(5.0, 5.5)]),
    ),
    (
      'no hoop at 5.4',
      hoops(const [left, middle, Hoop(5.3, 5.5)]),
      hoops(const [left, middle, Hoop(5.4, 5.5)]),
    ),
    (
      'no rim below 4.6',
      hoops(const [Hoop(1.2, 4.6), middle, right]),
      hoops(const [Hoop(1.2, 4.5), middle, right]),
    ),
    (
      'no rim above 8.0',
      hoops(const [Hoop(1.2, 8.0), middle, right]),
      hoops(const [Hoop(1.2, 8.1), middle, right]),
    ),
    (
      'hoops 1.8 apart',
      hoops(const [left, middle, right]),
      hoops(const [left, Hoop(2.9, 6.6), right]),
    ),
    (
      'a rim from 6.0 in the middle',
      hoops(const [left, Hoop(3.0, 6.0), right]),
      hoops(const [left, Hoop(3.0, 5.9), right]),
    ),
    (
      'a lower rim only left of 2.3',
      hoops(const [Hoop(2.2, 5.9), right], count: 4),
      hoops(const [Hoop(2.3, 5.9), right], count: 4),
    ),
    (
      'a lower rim only right of 3.7',
      hoops(const [left, Hoop(3.8, 5.9)], count: 4),
      hoops(const [left, Hoop(3.7, 5.9)], count: 4),
    ),
  ]) {
    test('a valid tank has $rule', () {
      expect(kept.valid, isTrue);
      expect(broken.valid, isFalse);
    });
  }
}
