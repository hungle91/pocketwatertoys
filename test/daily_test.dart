import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/daily.dart';
import 'package:pocketwatertoys/game/tank_config.dart';

/// Ten years of days, 1 January 2027 to 31 December 2036.
final days = [
  for (var i = 0; i < 3653; i++) dayKey(DateTime(2027, 1, 1 + i, 12)),
];

int tenths(double metres) => (metres * 10).round();

Set<int> range(int low, int high) => {for (var n = low; n <= high; n++) n};

void main() {
  test("the day changes at midnight on the player's clock", () {
    expect(dayKey(DateTime(2027, 3, 1, 23, 59)), 20270301);
    expect(dayKey(DateTime(2027, 3, 2, 0, 1)), 20270302);
  });

  test('a moment has the day of the clock here, however it is written', () {
    // The first and the last minute of a day: away from Greenwich, one of
    // them is on another date.
    for (final (hour, minute) in [(0, 0), (23, 59)]) {
      final moment = DateTime.utc(2027, 3, 1, hour, minute);
      expect(dayKey(moment), dayKey(moment.toLocal()));
    }
  });

  test('lib/game/daily.dart reads no clock and knows no time zone', () {
    final source = File('lib/game/daily.dart').readAsStringSync();
    final banned = RegExp(
      r'toUtc|isUtc|UTC|GMT|DateTime\.now|[A-Z][a-z]+/[A-Z]',
    );
    expect(banned.allMatches(source).map((m) => m[0]), isEmpty);
  });

  for (final toy in Toy.values) {
    test(
      '$toy: ten years of tanks are valid, none falls back on free play',
      () {
        expect((days.first, days.last), (20270101, 20361231));
        for (final day in days) {
          final ruled = drawDaily(toy, day);
          expect(ruled, isNotNull, reason: '$day');
          expect(ruled!.tank.valid, isTrue, reason: '$day');
          expect(dailyTank(toy, day).tank.toJson(), ruled.tank.toJson());
        }
      },
    );

    String tankJson(int day) => jsonEncode(dailyTank(toy, day).tank.toJson());

    test('$toy: a day has one tank', () {
      expect(tankJson(20270101), tankJson(20270101));
    });

    test('$toy: a year has at least 350 different tanks', () {
      final year = days.take(365).map(tankJson).toSet();
      expect(year.length, greaterThanOrEqualTo(350));
    });
  }

  // Every tank of the ten years with its goal, and the sizes it is built with,
  // as one hash for each toy. The first two toys keep the sizes they share.
  // Until version 1.0, replace a hash when the draw, [TankConfig.valid] or a
  // size changes on purpose. From 1.0 on a day keeps its tank and its goal for
  // good: two versions of the app, and the archive of past days, must show the
  // same one. A change then starts on a day, and the days before it keep their
  // hash.
  final toySizes = {
    Toy.fishing: [tankW, tankH, ...nozzleX, fishHalf, fishR],
    Toy.coins: [
      ...[tankW, tankH, ...nozzleX, coinHalf, coinR],
      ...[bankHalf, roofRise, bankDepth],
    ],
  };
  final sizes = [
    tankW,
    tankH,
    ...nozzleX,
    ringHalf,
    ringTube,
    ballR,
    pegR,
    hoopHalf,
    narrowHoopHalf,
    netDepth,
    netBottomHalf,
    for (final (x, y) in floorLine) ...[x, y],
  ].join(' ');
  for (final (toy, hash) in [
    (Toy.rings, '-298dbdd155beecad'),
    (Toy.hoops, '5721d5d5d6f1d6c8'),
    (Toy.fishing, '-eb3e285bcd88e74'),
    (Toy.coins, '-5e55418240a51dd9'),
  ]) {
    test('$toy: every day has the tank it had before', () {
      var fnv = 0xcbf29ce484222325;
      void mix(String text) {
        for (final unit in text.codeUnits) {
          fnv = (fnv ^ unit) * 0x100000001b3;
        }
      }

      mix(switch (toySizes[toy]) {
        null => sizes,
        final own => [
          ...own,
          for (final (x, y) in floorLine) ...[x, y],
        ].join(' '),
      });
      for (final day in days) {
        final RuledTank(:tank, :goal) = dailyTank(toy, day);
        mix('${jsonEncode(tank.toJson())} $goal');
      }
      expect(fnv.toRadixString(16), hash);
    });
  }

  // [TankConfig.valid] allows more than the draw does, so these hold the draw
  // to its own ranges, and to every value in them.
  Map<Rule, List<RuledTank>> byRule(Toy toy) {
    final tanks = <Rule, List<RuledTank>>{};
    for (final day in days) {
      final ruled = dailyTank(toy, day);
      (tanks[ruled.rule] ??= []).add(ruled);
    }
    // Each rule on about as many days as the others.
    for (final MapEntry(key: rule, value: ofRule) in tanks.entries) {
      expect(
        ofRule.length / days.length,
        closeTo(1 / tanks.length, 0.035),
        reason: '$rule',
      );
    }
    return tanks;
  }

  /// The number of pieces, the goal and the press limit of each tank.
  Set<(int, int, int?)> numbers(List<RuledTank> tanks) => {
    for (final RuledTank(:tank, :goal) in tanks)
      (tank.pieceCount, goal, tank.pressLimit),
  };

  test('hoops: a third of the days each match the colours, limit the presses '
      'and have narrow rims', () {
    final tanks = byRule(Toy.hoops);
    expect(
      tanks.keys,
      unorderedEquals([Rule.color, Rule.pressLimit, Rule.narrow]),
    );
    expect(numbers(tanks[Rule.color]!), {(4, 30, null), (6, 40, null)});
    expect(numbers(tanks[Rule.pressLimit]!), {
      (5, 30, 50), (6, 35, 60), (7, 40, 65), (8, 45, 75), //
    });
    expect(numbers(tanks[Rule.narrow]!), {
      (4, 35, 60), (5, 40, 65), (6, 45, 75), //
    });
  });

  test('rings: a third of the days each match the colours, limit the presses '
      'and keep the balance', () {
    final tanks = byRule(Toy.rings);
    expect(
      tanks.keys,
      unorderedEquals([Rule.color, Rule.pressLimit, Rule.balance]),
    );
    expect(numbers(tanks[Rule.color]!), {(4, 60, null), (6, 70, null)});
    expect(numbers(tanks[Rule.pressLimit]!), {
      (6, 70, 115), (7, 75, 125), (8, 80, 135), (9, 85, 140), (10, 90, 150), //
    });
    expect(numbers(tanks[Rule.balance]!), {
      for (final (count, goal) in [
        (6, 70),
        (7, 75),
        (8, 80),
        (9, 85),
        (10, 90),
      ])
        (count, goal, null),
    });
    expect({for (final r in tanks[Rule.balance]!) r.tank.balance}, {2});
  });

  test('fishing: half the days each match the colours and limit the '
      'presses', () {
    final tanks = byRule(Toy.fishing);
    expect(tanks.keys, unorderedEquals([Rule.color, Rule.pressLimit]));
    expect(numbers(tanks[Rule.color]!), {(4, 40, null), (6, 50, null)});
    expect(numbers(tanks[Rule.pressLimit]!), {
      (4, 40, 65), (5, 45, 75), (6, 50, 85), //
    });
  });

  test('coins: a third of the days each match the colours, limit the presses '
      'and keep the balance', () {
    final tanks = byRule(Toy.coins);
    expect(
      tanks.keys,
      unorderedEquals([Rule.color, Rule.pressLimit, Rule.balance]),
    );
    expect(numbers(tanks[Rule.color]!), {(4, 40, null), (6, 50, null)});
    expect(numbers(tanks[Rule.pressLimit]!), {
      (5, 45, 75), (6, 50, 85), (7, 55, 90), (8, 60, 100), //
    });
    expect(numbers(tanks[Rule.balance]!), {
      (6, 50, null), (7, 55, null), (8, 60, null), //
    });
    expect({for (final r in tanks[Rule.balance]!) r.tank.balance}, {2});
  });

  // For both, the targets at the sides are for one colour each or for none,
  // and the one in the middle is for every colour.
  for (final (toy, left, middle, right, matchedSides, sides, middles) in [
    (
      Toy.fishing,
      range(6, 15),
      range(25, 35),
      range(45, 54),
      range(35, 72),
      range(35, 72),
      range(50, 72),
    ),
    (
      Toy.coins,
      range(14, 18),
      {30},
      range(42, 46),
      range(56, 74),
      range(40, 74),
      range(40, 74),
    ),
  ]) {
    test('ten years of ${toy.name} tanks use the whole of what the draw '
        'allows', () {
      final xs = [<int>{}, <int>{}, <int>{}];
      final balancedYs = <int>{};
      final matchedYs = [<int>{}, <int>{}], ys = [<int>{}, <int>{}];
      final middleYs = <int>{};
      final pairs = <(int?, int?)>{};
      for (final day in days) {
        final ruled = dailyTank(toy, day);
        final tank = ruled.tank;
        final targets = [
          for (final Lure(:x, :y, :color) in tank.lures) (x, y, color),
          for (final Bank(:x, :y, :color) in tank.banks) (x, y, color),
        ];
        expect(targets, hasLength(3));
        for (final (i, (x, _, _)) in targets.indexed) {
          xs[i].add(tenths(x));
        }
        final [
          (_, leftY, leftColor),
          (_, middleY, any),
          (_, rightY, rightColor),
        ] = targets;
        final matched = ruled.rule == Rule.color;
        if (ruled.rule == Rule.balance) {
          balancedYs.addAll([tenths(leftY), tenths(rightY)]);
          expect(tenths(middleY), greaterThanOrEqualTo(56));
        } else {
          for (final (i, y) in [leftY, rightY].indexed) {
            (matched ? matchedYs : ys)[i].add(tenths(y));
          }
        }
        middleYs.add(tenths(middleY));
        expect(any, isNull);
        final colors = matched ? [leftColor!, rightColor!] : [0, 1, 2, 3];
        if (matched) {
          pairs.add((leftColor, rightColor));
        } else {
          expect([leftColor, rightColor], [null, null]);
        }
        expect(tank.pieceColors, [
          for (var i = 0; i < tank.pieceCount; i++) colors[i % colors.length],
        ]);
      }
      expect(xs, [left, middle, right]);
      expect(matchedYs, [matchedSides, matchedSides]);
      expect(ys, [sides, sides]);
      // Coins have to go into every bank, so none is low.
      expect(balancedYs, toy == Toy.coins ? range(56, 74) : isEmpty);
      expect(middleYs, middles);
      expect(pairs, {
        for (var a = 0; a < 4; a++)
          for (var b = 0; b < 4; b++)
            if (a != b) (a, b),
      });
    });
  }

  test('ten years of hoops tanks use the whole of what the draw allows', () {
    final leftRims = <int>{}, middleRims = <int>{}, rightRims = <int>{};
    final pairs = <(int?, int?)>{};
    final lefts = <int>{}, middles = <int>{}, rights = <int>{};
    final narrowMiddleRims = <int>{}, narrowSideRims = <int>{};
    for (final day in days) {
      final ruled = dailyTank(Toy.hoops, day);
      final [left, middle, right] = ruled.tank.hoops;
      final pieces = ruled.tank.pieceColors;
      if (ruled.rule == Rule.narrow) {
        lefts.add(tenths(left.x));
        middles.add(tenths(middle.x));
        rights.add(tenths(right.x));
        narrowMiddleRims.add(tenths(middle.y));
        narrowSideRims.addAll([tenths(left.y), tenths(right.y)]);
      } else {
        expect([left.x, middle.x, right.x], [1.2, 3.0, 4.8]);
        middleRims.add(tenths(middle.y));
        leftRims.add(tenths(left.y));
        rightRims.add(tenths(right.y));
      }
      expect(middle.color, isNull);
      if (ruled.rule == Rule.color) {
        pairs.add((left.color, right.color));
        final two = [left.color, right.color];
        expect(pieces, [for (var i = 0; i < pieces.length; i++) two[i % 2]]);
      } else {
        expect([left.color, right.color], [null, null]);
        expect(pieces, [for (var i = 0; i < pieces.length; i++) i % 4]);
      }
    }
    expect(middleRims, range(60, 80));
    expect(leftRims, range(46, 80));
    expect(rightRims, range(46, 80));
    expect(pairs, {
      for (var a = 0; a < 4; a++)
        for (var b = 0; b < 4; b++)
          if (a != b) (a, b),
    });
    // From either glass, 0.7 to 0.9 with a middle hoop 1.8 or more away.
    final left = {...range(7, 9), ...range(12, 17)};
    expect(lefts, left);
    expect(rights, {for (final x in left) 60 - x});
    expect(middles, {...range(25, 27), ...range(33, 35)});
    expect(narrowMiddleRims, range(60, 70));
    expect(narrowSideRims, range(46, 70));
  });

  test('ten years of rings tanks use the whole of what the draw allows', () {
    final lefts = <int>{}, rights = <int>{}, gaps = <int>{};
    final leftBases = <int>{}, rightBases = <int>{};
    final lows = <int>{}, highs = <int>{}, pegColors = <int>{};
    var threePegs = 0, highFirsts = 0, rightmosts = 0;
    for (final day in days) {
      final ruled = dailyTank(Toy.rings, day);
      final tank = ruled.tank;
      final matched = ruled.rule == Rule.color;
      final colors = matched
          ? [for (final peg in tank.pegs) peg.color!]
          : const [0, 1, 2, 3, 4];
      expect(colors.toSet(), hasLength(colors.length));
      if (matched) pegColors.addAll(colors);
      expect(tank.pieceColors, [
        for (var i = 0; i < tank.pieceCount; i++) colors[i % colors.length],
      ]);
      for (final peg in tank.pegs) {
        expect(tenths(peg.top) - tenths(peg.base), 24);
        if (!matched) expect(peg.color, isNull);
      }
      final base = [for (final peg in tank.pegs) tenths(peg.base)];
      if (tank.pegs.length == 2) {
        final left = tenths(tank.pegs[0].x), right = tenths(tank.pegs[1].x);
        lefts.add(left);
        rights.add(right);
        gaps.add(right - left);
        leftBases.add(base[0]);
        rightBases.add(base[1]);
        if (right == 47) rightmosts++;
      } else {
        threePegs++;
        // Four rings in three colours would leave one peg with a single ring.
        if (matched) expect(tank.pieceCount, 6);
        expect([for (final peg in tank.pegs) peg.x], [1.3, 3.0, 4.7]);
        final highFirst = base[0] > base[1];
        if (highFirst) highFirsts++;
        (highFirst ? highs : lows)
          ..add(base[0])
          ..add(base[2]);
        (highFirst ? lows : highs).add(base[1]);
      }
    }
    expect(pegColors, range(0, 4));
    expect(lefts, range(13, 25)..remove(17));
    expect(rights, range(35, 47)..remove(43));
    expect(gaps, range(22, 34));
    expect(leftBases, range(26, 50));
    expect(rightBases, range(26, 50));
    expect(lows, range(26, 34));
    expect(highs, range(42, 50));
    expect(threePegs / days.length, inInclusiveRange(0.30, 0.37));
    expect(highFirsts / threePegs, inInclusiveRange(0.45, 0.55));
    // One pair in six has its right peg at 4.7. A draw of the left peg and
    // then of the right one puts it there on 27% of the days.
    final twoPegs = days.length - threePegs;
    expect(rightmosts / twoPegs, inInclusiveRange(0.13, 0.20));
  });
}
