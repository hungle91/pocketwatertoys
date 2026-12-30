import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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

  for (final toy in Toy.values.where((toy) => !toy.freeOnly)) {
    test(
      '$toy: ten years of tanks are valid, none falls back on free play',
      () {
        expect((days.first, days.last), (20270101, 20361231));
        for (final day in days) {
          final tank = drawDaily(toy, day);
          expect(tank, isNotNull, reason: '$day');
          expect(tank!.valid, isTrue, reason: '$day');
          expect(dailyConfig(toy, day).toJson(), tank.toJson());
        }
      },
    );

    String tankJson(int day) => jsonEncode(dailyConfig(toy, day).toJson());

    test('$toy: a day has one tank', () {
      expect(tankJson(20270101), tankJson(20270101));
    });

    test('$toy: a year has at least 350 different tanks', () {
      final year = days.take(365).map(tankJson).toSet();
      expect(year.length, greaterThanOrEqualTo(350));
    });
  }

  // Every tank of the ten years and the sizes it is built with, as one hash
  // for each toy. Until version 1.0, replace a hash when the draw,
  // [TankConfig.valid] or a size changes on purpose. From 1.0 on a day keeps
  // its tank for good: two versions of the app, and the archive of past days,
  // must show the same one. A change then starts on a day, and the days
  // before it keep their hash.
  final sizes = [
    tankW,
    tankH,
    ...nozzleX,
    ringHalf,
    ringTube,
    ballR,
    pegR,
    hoopHalf,
    netDepth,
    netBottomHalf,
    for (final (x, y) in floorLine) ...[x, y],
  ].join(' ');
  for (final (toy, hash) in [
    (Toy.rings, '-3a1a122c2e42604c'),
    (Toy.hoops, '3a59217383cac3dc'),
  ]) {
    test('$toy: every day has the tank it had before', () {
      var fnv = 0xcbf29ce484222325;
      void mix(String text) {
        for (final unit in text.codeUnits) {
          fnv = (fnv ^ unit) * 0x100000001b3;
        }
      }

      mix(sizes);
      for (final day in days) {
        mix(jsonEncode(dailyConfig(toy, day).toJson()));
      }
      expect(fnv.toRadixString(16), hash);
    });
  }

  // [TankConfig.valid] allows more than the draw does, so these hold the draw
  // to its own ranges, and to every value in them.
  test('ten years of hoops tanks use the whole of what the draw allows', () {
    final counts = <int>{}, middleRims = <int>{};
    final leftRims = <int>{}, rightRims = <int>{};
    for (final day in days) {
      final tank = dailyConfig(Toy.hoops, day);
      final colors = [for (var i = 0; i < tank.pieceCount; i++) i % 4];
      expect(tank.pieceColors, colors);
      expect([for (final hoop in tank.hoops) hoop.x], [1.2, 3.0, 4.8]);
      counts.add(tank.pieceCount);
      leftRims.add(tenths(tank.hoops[0].y));
      middleRims.add(tenths(tank.hoops[1].y));
      rightRims.add(tenths(tank.hoops[2].y));
    }
    expect(counts, range(5, 8));
    expect(leftRims, range(46, 80));
    expect(middleRims, range(60, 80));
    expect(rightRims, range(46, 80));
  });

  test('ten years of rings tanks use the whole of what the draw allows', () {
    final counts = <int>{}, lefts = <int>{}, rights = <int>{}, gaps = <int>{};
    final leftBases = <int>{}, rightBases = <int>{};
    final lows = <int>{}, highs = <int>{};
    var threePegs = 0, highFirsts = 0, rightmosts = 0;
    for (final day in days) {
      final tank = dailyConfig(Toy.rings, day);
      final colors = [for (var i = 0; i < tank.pieceCount; i++) i % 5];
      expect(tank.pieceColors, colors);
      counts.add(tank.pieceCount);
      for (final peg in tank.pegs) {
        expect(tenths(peg.top) - tenths(peg.base), 24);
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
        expect([for (final peg in tank.pegs) peg.x], [1.3, 3.0, 4.7]);
        final highFirst = base[0] > base[1];
        if (highFirst) highFirsts++;
        (highFirst ? highs : lows)
          ..add(base[0])
          ..add(base[2]);
        (highFirst ? lows : highs).add(base[1]);
      }
    }
    expect(counts, range(6, 10));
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
