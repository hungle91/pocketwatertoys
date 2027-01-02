import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show initializeForge2D;
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_sim.dart';
import 'package:pocketwatertoys/theme/tokens.dart';

import '../tool/make_challenge_lines.dart' show linesFile, play;

void main() {
  test('there are eight challenges for each toy, under ids that stay', () {
    expect(challenges, hasLength(32));
    for (final toy in Toy.values) {
      expect(
        {
          for (final c in challenges)
            if (c.tank.toy == toy) c.id,
        },
        {for (var n = 1; n <= 8; n++) '${toy.name}.$n'},
      );
    }
  });

  for (final Challenge(:id, :tank, :goal) in challenges) {
    test('$id: a valid tank with one main rule and a goal below its limit', () {
      expect(tank.valid, isTrue);
      final colors = [
        for (final peg in tank.pegs) ?peg.color,
        for (final hoop in tank.hoops) ?hoop.color,
        for (final lure in tank.lures) ?lure.color,
        for (final bank in tank.banks) ?bank.color,
      ];
      final limit = tank.pressLimit;
      expect(
        [
          colors.isNotEmpty,
          tank.balance != null,
          tank.narrow,
          limit != null && !tank.narrow,
        ].where((rule) => rule),
        hasLength(1),
      );
      if (tank.narrow) expect(limit, isNotNull);
      if (limit != null) expect(goal, lessThan(limit));
      expect([
        ...colors,
        ...tank.pieceColors,
      ], everyElement(inExclusiveRange(-1, AppColors.pieces.length)));
    });
  }

  test('stars: finished, the rule kept, and within the goal', () {
    const challenge = Challenge('x', freeRings, goal: 40);
    expect(challenge.stars(presses: 40, broken: false), 3);
    expect(challenge.stars(presses: 41, broken: false), 2);
    expect(challenge.stars(presses: 41, broken: true), 1);
    expect(challenge.stars(presses: 1, broken: true), 1);
  });

  test('the presses count up to the goal, then to the limit, if any', () {
    const limited = Challenge(
      'x',
      TankConfig.rings(
        pegs: [Peg(2.0, 2.4, 4.8)],
        pieceColors: [0, 1, 2],
        pressLimit: 60,
      ),
      goal: 40,
    );
    const free = Challenge('x', freeRings, goal: 40);
    for (final (presses, most) in [(0, 40), (40, 40), (41, 60), (60, 60)]) {
      expect(limited.pressTarget(presses: presses, broken: false), most);
    }
    expect(limited.pressTarget(presses: 61, broken: true), isNull);
    expect(limited.pressTarget(presses: 1, broken: true), isNull);
    expect(free.pressTarget(presses: 40, broken: false), 40);
    expect(free.pressTarget(presses: 41, broken: false), isNull);
  });

  test('each names its main rule', () {
    expect(
      [for (final challenge in challenges) challenge.rule],
      [
        Rule.pressLimit, Rule.color, Rule.balance, Rule.pressLimit, //
        Rule.color, Rule.balance, Rule.color, Rule.pressLimit,
        Rule.pressLimit, Rule.color, Rule.narrow, Rule.pressLimit,
        Rule.color, Rule.pressLimit, Rule.color, Rule.narrow,
        Rule.pressLimit, Rule.color, Rule.pressLimit, Rule.color,
        Rule.pressLimit, Rule.color, Rule.pressLimit, Rule.color,
        Rule.pressLimit, Rule.color, Rule.balance, Rule.pressLimit,
        Rule.color, Rule.balance, Rule.color, Rule.pressLimit,
      ],
    );
  });

  // The physics repeats to the last bit on the development Mac only: a new
  // Flutter or Xcode can call for new lines, as for the hashes of trace_test.
  group('three stars can be earned on', () {
    setUpAll(initializeForge2D);
    final lines = jsonDecode(linesFile.readAsStringSync()) as Map;

    for (final challenge in challenges) {
      test(challenge.id, () {
        final sim = TankSim(challenge.tank);
        addTearDown(sim.dispose);
        play(sim, [
          for (final [int pump, int hold, int rest]
              in lines[challenge.id] as List)
            (pump, hold, rest),
        ]);
        expect(
          (
            done: sim.done,
            stars: challenge.stars(presses: sim.presses, broken: sim.broken),
          ),
          (done: true, stars: 3),
          reason:
              '${sim.scored} scored after ${sim.presses} presses; for a new '
              'line run: flutter test tool/make_challenge_lines.dart',
        );
      });
    }
  });
}
