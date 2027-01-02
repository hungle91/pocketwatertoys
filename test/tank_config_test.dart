import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/game/tank_config.dart';

TankConfig rings(List<Peg> pegs, {int count = 10}) =>
    TankConfig.rings(pegs: pegs, pieceColors: List.filled(count, 0));

TankConfig hoops(
  List<Hoop> hoops, {
  int count = 8,
  bool narrow = false,
  double drag = 2,
}) => TankConfig.hoops(
  hoops: hoops,
  pieceColors: List.filled(count, 0),
  narrow: narrow,
  waterDrag: drag,
);

TankConfig fishing(List<Lure> lures, {int count = 6, double drag = 2}) =>
    TankConfig.fishing(
      lures: lures,
      pieceColors: List.filled(count, 0),
      waterDrag: drag,
    );

TankConfig coins(
  List<Bank> banks, {
  int count = 8,
  int? balance,
  double drag = 2,
}) => TankConfig.coins(
  banks: banks,
  pieceColors: List.filled(count, 0),
  balance: balance,
  waterDrag: drag,
);

void main() {
  test('the free tanks are valid', () {
    expect(freeRings.valid, isTrue);
    expect(freeHoops.valid, isTrue);
    expect(freeFishing.valid, isTrue);
    expect(freeCoins.valid, isTrue);
  });

  test('a tank of coins is its banks and its coins', () {
    expect(
      jsonEncode(freeCoins.toJson()),
      '{"toy":"coins","pegs":[],"hoops":[],"pieceColors":[0,1,2,3,0,1,2,3],'
      '"banks":[{"x":2.2,"y":3.6},{"x":3.0,"y":7.2},{"x":3.8,"y":5.2}]}',
    );
  });

  test('a tank of fish is its lures and its fish', () {
    expect(
      jsonEncode(freeFishing.toJson()),
      '{"toy":"fishing","pegs":[],"hoops":[],"pieceColors":[0,1,2,3,0,1],'
      '"lures":[{"x":1.2,"y":5.0},{"x":3.0,"y":6.5},{"x":4.8,"y":4.0}]}',
    );
  });

  test('a tank without rules is the JSON it was before there were rules', () {
    expect(
      jsonEncode(freeRings.toJson()),
      '{"toy":"rings","pegs":[{"x":2.0,"base":2.4,"top":4.8},'
      '{"x":4.1,"base":4.2,"top":6.6}],"hoops":[],'
      '"pieceColors":[0,1,2,3,4,0,1,2,3,4]}',
    );
    expect(
      jsonEncode(freeHoops.toJson()),
      '{"toy":"hoops","pegs":[],"hoops":[{"x":1.2,"y":4.6},'
      '{"x":3.0,"y":6.6},{"x":4.8,"y":5.5}],'
      '"pieceColors":[0,1,2,3,0,1,2,3]}',
    );
  });

  test('a rule is part of what a tank is', () {
    final rings = TankConfig.rings(
      pegs: const [Peg(3.0, 3.0, 5.4, color: 2)],
      pieceColors: const [2, 2, 2],
      pressLimit: 9,
      balance: 1,
    ).toJson();
    expect(rings['pressLimit'], 9);
    expect(rings['balance'], 1);
    expect(
      jsonEncode(rings['pegs']),
      '[{"x":3.0,"base":3.0,"top":5.4,"color":2}]',
    );

    final hoops = TankConfig.hoops(
      hoops: const [Hoop(1.2, 5.0, color: 1), Hoop(4.8, 5.5)],
      pieceColors: const [1, 1, 1],
      pressLimit: 4,
    ).toJson();
    expect(hoops['pressLimit'], 4);
    expect(hoops.containsKey('narrow'), isFalse);
    expect(
      TankConfig.hoops(
        hoops: freeHoops.hoops,
        pieceColors: freeHoops.pieceColors,
        narrow: true,
      ).toJson()['narrow'],
      isTrue,
    );
    expect(
      jsonEncode(hoops['hoops']),
      '[{"x":1.2,"y":5.0,"color":1},{"x":4.8,"y":5.5}]',
    );
  });

  test('the rules and the water of a tank of fish or coins are part of what it '
      'is', () {
    expect(
      jsonEncode(
        const TankConfig.fishing(
          lures: [Lure(1.2, 5.0, color: 1), Lure(4.8, 5.0)],
          pieceColors: [1, 2, 1],
          pressLimit: 50,
          waterDrag: 3,
        ).toJson(),
      ),
      '{"toy":"fishing","pegs":[],"hoops":[],"pieceColors":[1,2,1],'
      '"lures":[{"x":1.2,"y":5.0,"color":1},{"x":4.8,"y":5.0}],'
      '"pressLimit":50,"waterDrag":3.0}',
    );
    expect(
      jsonEncode(
        const TankConfig.coins(
          banks: [Bank(1.8, 6.0, color: 1), Bank(4.2, 6.0)],
          pieceColors: [1, 2, 1],
          balance: 2,
        ).toJson(),
      ),
      '{"toy":"coins","pegs":[],"hoops":[],"pieceColors":[1,2,1],'
      '"banks":[{"x":1.8,"y":6.0,"color":1},{"x":4.2,"y":6.0}],"balance":2}',
    );
  });

  test('water is part of what a tank is, unless it is the normal water', () {
    Object? drag(double drag) =>
        hoops(freeHoops.hoops, drag: drag).toJson()['waterDrag'];
    expect(drag(3), 3);
    expect(drag(2), isNull);
  });

  const peg = Peg(3.0, 3.0, 5.4);
  const left = Hoop(1.2, 5.0), middle = Hoop(3.0, 6.6), right = Hoop(4.8, 5.5);
  const twoPegs = [Peg(1.3, 3.0, 5.4), Peg(3.5, 3.0, 5.4)];
  const ownPegs = [Peg(1.3, 3.0, 5.4, color: 0), Peg(3.5, 3.0, 5.4, color: 1)];
  const ownHoops = [
    Hoop(1.2, 5.0, color: 0),
    Hoop(3.0, 6.6, color: 1),
    Hoop(4.8, 5.5, color: 1),
  ];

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
    (
      'a peg for the colour of each ring',
      const TankConfig.rings(pegs: ownPegs, pieceColors: [0, 1, 0, 1]),
      const TankConfig.rings(pegs: ownPegs, pieceColors: [0, 1, 0, 2]),
    ),
    (
      'a peg of no colour for the other rings',
      const TankConfig.rings(
        pegs: [Peg(1.3, 3.0, 5.4, color: 0), Peg(3.5, 3.0, 5.4)],
        pieceColors: [0, 1, 2],
      ),
      const TankConfig.rings(
        pegs: [Peg(1.3, 3.0, 5.4, color: 0), Peg(3.5, 3.0, 5.4, color: 1)],
        pieceColors: [0, 1, 2],
      ),
    ),
    (
      '3 balls of a colour for each hoop of that colour',
      const TankConfig.hoops(hoops: ownHoops, pieceColors: [0, 0, 0, 1, 1, 1]),
      const TankConfig.hoops(hoops: ownHoops, pieceColors: [0, 0, 0, 0, 1, 1]),
    ),
    (
      'a hoop of no colour for the balls that are too many',
      const TankConfig.hoops(
        hoops: [Hoop(1.2, 5.0, color: 0), middle, Hoop(4.8, 5.5, color: 1)],
        pieceColors: [0, 0, 0, 0, 1, 1],
      ),
      const TankConfig.hoops(hoops: ownHoops, pieceColors: [0, 0, 0, 0, 1, 1]),
    ),
    (
      '3 of those balls for each hoop of no colour',
      const TankConfig.hoops(
        hoops: [Hoop(1.2, 5.0, color: 1), middle, right],
        pieceColors: [0, 0, 0, 0, 0, 0],
      ),
      const TankConfig.hoops(
        hoops: [Hoop(1.2, 5.0, color: 1), middle, right],
        pieceColors: [0, 0, 0, 0, 0, 0, 0],
      ),
    ),
    (
      '2 pegs to balance',
      TankConfig.rings(
        pegs: twoPegs,
        pieceColors: List.filled(10, 0),
        balance: 1,
      ),
      TankConfig.rings(
        pegs: const [peg],
        pieceColors: List.filled(10, 0),
        balance: 1,
      ),
    ),
    (
      'a balance of 1 or more',
      TankConfig.rings(
        pegs: twoPegs,
        pieceColors: List.filled(10, 0),
        balance: 1,
      ),
      TankConfig.rings(
        pegs: twoPegs,
        pieceColors: List.filled(10, 0),
        balance: 0,
      ),
    ),
    (
      'no balance on coloured pegs',
      TankConfig.rings(
        pegs: twoPegs,
        pieceColors: List.filled(10, 0),
        balance: 1,
      ),
      TankConfig.rings(
        pegs: const [Peg(1.3, 3.0, 5.4), Peg(3.5, 3.0, 5.4, color: 0)],
        pieceColors: List.filled(10, 0),
        balance: 1,
      ),
    ),
    (
      'a narrow hoop at 2.7 but none at 2.8',
      hoops(const [
        Hoop(0.8, 5.0),
        Hoop(2.7, 6.6),
        Hoop(4.6, 5.5),
      ], narrow: true),
      hoops(const [
        Hoop(0.8, 5.0),
        Hoop(2.8, 6.6),
        Hoop(4.6, 5.5),
      ], narrow: true),
    ),
    (
      'a narrow hoop at 3.3 but none at 3.2',
      hoops(const [
        Hoop(1.4, 5.0),
        Hoop(3.3, 6.6),
        Hoop(5.2, 5.5),
      ], narrow: true),
      hoops(const [
        Hoop(1.4, 5.0),
        Hoop(3.2, 6.6),
        Hoop(5.2, 5.5),
      ], narrow: true),
    ),
    (
      'a hoop in the middle only with wide rims',
      hoops(const [left, middle, right]),
      hoops(const [left, middle, right], narrow: true),
    ),
    (
      'a press limit of 1 or more on rings',
      TankConfig.rings(
        pegs: const [peg],
        pieceColors: List.filled(10, 0),
        pressLimit: 1,
      ),
      TankConfig.rings(
        pegs: const [peg],
        pieceColors: List.filled(10, 0),
        pressLimit: 0,
      ),
    ),
    (
      'a press limit of 1 or more on hoops',
      TankConfig.hoops(
        hoops: const [left, middle, right],
        pieceColors: List.filled(8, 0),
        pressLimit: 1,
      ),
      TankConfig.hoops(
        hoops: const [left, middle, right],
        pieceColors: List.filled(8, 0),
        pressLimit: 0,
      ),
    ),
    (
      'no water thinner than 1.3',
      hoops(const [left, middle, right], drag: 1.3),
      hoops(const [left, middle, right], drag: 1.2),
    ),
    (
      'no water thicker than 3.0',
      hoops(const [left, middle, right], drag: 3),
      hoops(const [left, middle, right], drag: 3.1),
    ),
    (
      'only a number for its water',
      hoops(const [left, middle, right]),
      hoops(const [left, middle, right], drag: double.nan),
    ),
    (
      'a hoop by the left glass, but not in thin water',
      hoops(const [Hoop(0.9, 5.0), middle, right], drag: 2),
      hoops(const [Hoop(0.9, 5.0), middle, right], drag: 1.9),
    ),
    (
      'a hoop by the right glass, but not in thin water',
      hoops(const [left, middle, Hoop(5.1, 5.5)], drag: 2),
      hoops(const [left, middle, Hoop(5.1, 5.5)], drag: 1.9),
    ),
    (
      'narrow rims only in normal water',
      hoops(const [left, Hoop(4.6, 5.5)], count: 4, narrow: true),
      hoops(const [left, Hoop(4.6, 5.5)], count: 4, narrow: true, drag: 2.1),
    ),
    (
      'its lures on the grid of 0.1',
      fishing(const [Lure(1.2, 5.0)]),
      fishing(const [Lure(1.25, 5.0)]),
    ),
    ('a lure', fishing(const [Lure(3.0, 6.5)]), fishing(const [])),
    (
      'its lures clear of the left glass',
      fishing(const [Lure(0.5, 5.0)]),
      fishing(const [Lure(0.4, 5.0), Lure(1.2, 5.0)]),
    ),
    (
      'its lures clear of the right glass',
      fishing(const [Lure(5.5, 5.0)]),
      fishing(const [Lure(5.6, 5.0), Lure(4.8, 5.0)]),
    ),
    (
      'its lures above the pile of fish',
      fishing(const [Lure(1.2, 3.0)]),
      fishing(const [Lure(1.2, 2.9), Lure(4.8, 5.0)]),
    ),
    (
      'its lures below the lid',
      fishing(const [Lure(1.2, 8.0)]),
      fishing(const [Lure(1.2, 8.1), Lure(4.8, 5.0)]),
    ),
    (
      'a lure out of the still water on the left',
      fishing(const [Lure(1.5, 6.4)]),
      fishing(const [Lure(1.6, 6.4)]),
    ),
    (
      'a lure out of the still water on the right',
      fishing(const [Lure(4.5, 6.4)]),
      fishing(const [Lure(4.4, 6.4)]),
    ),
    (
      'a lure above the still water',
      fishing(const [Lure(3.0, 6.5)]),
      fishing(const [Lure(3.0, 6.4)]),
    ),
    (
      'such a lure for each colour of its fish',
      const TankConfig.fishing(
        lures: [Lure(1.2, 5.0, color: 0), Lure(3.0, 6.5, color: 1)],
        pieceColors: [0, 1, 0, 1],
      ),
      const TankConfig.fishing(
        lures: [Lure(1.2, 5.0, color: 0), Lure(3.0, 6.4, color: 1)],
        pieceColors: [0, 1, 0, 1],
      ),
    ),
    (
      'a lure for every colour beside those for one',
      const TankConfig.fishing(
        lures: [Lure(1.2, 5.0, color: 0), Lure(3.0, 6.5)],
        pieceColors: [0, 1, 2],
      ),
      const TankConfig.fishing(
        lures: [Lure(1.2, 5.0, color: 0), Lure(3.0, 6.5, color: 1)],
        pieceColors: [0, 1, 2],
      ),
    ),
    (
      'its lures so far apart that no mouth is in reach of two',
      fishing(const [Lure(1.2, 5.0), Lure(1.2, 5.8)]),
      fishing(const [Lure(1.2, 5.0), Lure(1.2, 5.7)]),
    ),
    (
      'its lures as far apart when one hangs across from the other',
      fishing(const [Lure(1.2, 5.0), Lure(1.8, 5.6)]),
      fishing(const [Lure(1.2, 5.0), Lure(1.7, 5.6)]),
    ),
    (
      'water for its fish as thin as was measured',
      fishing(freeFishing.lures, drag: thinnestDrag),
      fishing(freeFishing.lures, drag: thinnestDrag - 0.1),
    ),
    (
      'at least three fish',
      fishing(freeFishing.lures, count: 3),
      fishing(freeFishing.lures, count: 2),
    ),
    (
      'at most six fish, one for each place below the lid',
      fishing(freeFishing.lures, count: 6),
      fishing(freeFishing.lures, count: 7),
    ),
    (
      'its banks on the grid of 0.1',
      coins(const [Bank(3.0, 6.0)]),
      coins(const [Bank(3.0, 6.05)]),
    ),
    ('a bank', coins(const [Bank(3.0, 6.0)]), coins(const [])),
    (
      'its banks clear of the left jet',
      coins(const [Bank(1.4, 6.0)]),
      coins(const [Bank(1.3, 6.0), Bank(3.0, 6.0)]),
    ),
    (
      'its banks clear of the right jet',
      coins(const [Bank(4.6, 6.0)]),
      coins(const [Bank(4.7, 6.0), Bank(3.0, 6.0)]),
    ),
    (
      'its banks above the pile of coins',
      coins(const [Bank(1.8, 3.6), Bank(3.0, 6.0)]),
      coins(const [Bank(1.8, 3.5), Bank(3.0, 6.0)]),
    ),
    (
      'its banks where thin water lifts a coin over them',
      coins(const [Bank(1.8, 7.4), Bank(3.0, 6.0)]),
      coins(const [Bank(1.8, 7.5), Bank(3.0, 6.0)]),
    ),
    (
      'a bank that is high enough',
      coins(const [Bank(3.0, 5.6)]),
      coins(const [Bank(3.0, 5.5)]),
    ),
    (
      'such a bank for each colour of its coins',
      const TankConfig.coins(
        banks: [Bank(1.8, 5.6, color: 0), Bank(4.2, 5.6, color: 1)],
        pieceColors: [0, 1, 0, 1],
      ),
      const TankConfig.coins(
        banks: [Bank(1.8, 5.6, color: 0), Bank(4.2, 5.5, color: 1)],
        pieceColors: [0, 1, 0, 1],
      ),
    ),
    (
      'no gap between two banks that a coin wedges in',
      coins(const [Bank(1.8, 6.0), Bank(3.0, 6.0)]),
      coins(const [Bank(1.9, 6.0), Bank(3.0, 6.0)]),
    ),
    (
      'banks that are closer only with one well above the other',
      coins(const [Bank(2.2, 5.2), Bank(3.0, 7.2)]),
      coins(const [Bank(2.2, 5.3), Bank(3.0, 7.2)]),
    ),
    (
      'two banks to balance',
      coins(const [Bank(1.8, 6.0), Bank(4.2, 6.0)], balance: 1),
      coins(const [Bank(3.0, 6.0)], balance: 1),
    ),
    (
      'only banks that are high enough to balance',
      coins(const [Bank(1.8, 5.6), Bank(4.2, 6.0)], balance: 1),
      coins(const [Bank(1.8, 5.5), Bank(4.2, 6.0)], balance: 1),
    ),
    (
      'a balance of its banks that one coin does not break',
      coins(const [Bank(1.8, 6.0), Bank(4.2, 6.0)], balance: 1),
      coins(const [Bank(1.8, 6.0), Bank(4.2, 6.0)], balance: 0),
    ),
    (
      'no balance of banks for one colour',
      const TankConfig.coins(
        banks: [Bank(1.8, 6.0), Bank(4.2, 6.0)],
        pieceColors: [0, 1, 0],
        balance: 1,
      ),
      const TankConfig.coins(
        banks: [Bank(1.8, 6.0, color: 0), Bank(4.2, 6.0)],
        pieceColors: [0, 1, 0],
        balance: 1,
      ),
    ),
    (
      'water for its coins as thick as was measured',
      coins(freeCoins.banks, drag: thickestDrag),
      coins(freeCoins.banks, drag: thickestDrag + 0.1),
    ),
    (
      'at least three coins',
      coins(freeCoins.banks, count: 3),
      coins(freeCoins.banks, count: 2),
    ),
    (
      'at most eight coins, as many as a bank has room for',
      coins(freeCoins.banks, count: 8),
      coins(freeCoins.banks, count: 9),
    ),
  ]) {
    test('a valid tank has $rule', () {
      expect(kept.valid, isTrue);
      expect(broken.valid, isFalse);
    });
  }
}
