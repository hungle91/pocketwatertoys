import 'tank_config.dart';

/// What a tank with stars asks for. A narrow rim comes with a press limit.
enum Rule { color, pressLimit, balance, narrow }

/// A tank with a rule, and what a round on it is worth: a challenge, or the
/// daily tank.
class RuledTank {
  const RuledTank(this.tank, {required this.goal});

  final TankConfig tank;

  /// The most presses that still earn the third star.
  final int goal;

  static const maxStars = 3;

  /// The main rule of the tank.
  Rule get rule => tank.narrow
      ? Rule.narrow
      : tank.balance != null
      ? Rule.balance
      : tank.pressLimit != null
      ? Rule.pressLimit
      : Rule.color;

  /// The stars of a finished round. During a round, those it can still earn.
  int stars({required int presses, required bool broken}) => broken
      ? 1
      : presses > goal
      ? 2
      : maxStars;

  /// The most presses that keep every star the round can still earn. Null once
  /// no star depends on the presses any more.
  int? pressTarget({required int presses, required bool broken}) =>
      switch (stars(presses: presses, broken: broken)) {
        maxStars => goal,
        2 => tank.pressLimit,
        _ => null,
      };
}

/// One of the tanks of [challenges].
class Challenge extends RuledTank {
  const Challenge(this.id, super.tank, {required super.goal});

  /// The key of its stars in storage. From 1.0 on an id stays with its
  /// challenge and is never used again, whatever the order of the list.
  final String id;

  /// Names its unfinished round in storage.
  String get key => '${Mode.challenge.name}.$id';
}

/// Every challenge, eight for each toy, from easy to hard. Each tank has one
/// main rule. A narrow rim cannot be broken, so it comes with a press limit.
///
/// After a change to a tank or a goal, run `tool/make_challenge_lines.dart`.
const challenges = [
  Challenge(
    'rings.1',
    TankConfig.rings(
      pegs: [Peg(1.6, 2.6, 5.0), Peg(4.4, 2.6, 5.0)],
      pieceColors: [0, 1, 2, 3],
      pressLimit: 115,
    ),
    goal: 70,
  ),
  Challenge(
    'rings.2',
    TankConfig.rings(
      pegs: [Peg(1.6, 2.6, 5.0, color: 0), Peg(4.4, 2.6, 5.0, color: 4)],
      pieceColors: [0, 4, 0, 4],
    ),
    goal: 45,
  ),
  Challenge(
    'rings.3',
    TankConfig.rings(
      pegs: [Peg(1.6, 3.0, 5.4), Peg(4.4, 3.0, 5.4)],
      pieceColors: [0, 1, 2, 0, 1, 2],
      balance: 2,
    ),
    goal: 75,
  ),
  Challenge(
    'rings.4',
    TankConfig.rings(
      pegs: [Peg(2.0, 2.4, 4.8), Peg(4.1, 4.2, 6.6)],
      pieceColors: [0, 1, 2, 3, 4, 0],
      pressLimit: 115,
    ),
    goal: 70,
  ),
  Challenge(
    'rings.5',
    TankConfig.rings(
      pegs: [Peg(1.5, 4.0, 6.4, color: 1), Peg(4.4, 2.8, 5.2, color: 3)],
      pieceColors: [1, 3, 1, 3, 1, 3],
    ),
    goal: 75,
  ),
  Challenge(
    'rings.6',
    TankConfig.rings(
      pegs: [Peg(1.6, 3.6, 6.0), Peg(4.4, 3.6, 6.0)],
      pieceColors: [0, 1, 2, 0, 1, 2],
      balance: 1,
    ),
    goal: 85,
  ),
  Challenge(
    'rings.7',
    TankConfig.rings(
      pegs: [
        Peg(1.3, 4.4, 6.8, color: 0),
        Peg(3.0, 2.6, 5.0, color: 2),
        Peg(4.7, 4.4, 6.8, color: 4),
      ],
      pieceColors: [0, 2, 4, 0, 2, 4],
    ),
    goal: 75,
  ),
  Challenge(
    'rings.8',
    TankConfig.rings(
      pegs: [Peg(1.4, 4.6, 7.0), Peg(4.6, 4.6, 7.0)],
      pieceColors: [0, 1, 2, 3, 4, 0, 1, 2],
      pressLimit: 130,
    ),
    goal: 75,
  ),
  Challenge(
    'hoops.1',
    TankConfig.hoops(
      hoops: [Hoop(1.2, 5.0), Hoop(4.8, 5.0)],
      pieceColors: [0, 1, 2, 3],
      pressLimit: 55,
    ),
    goal: 35,
  ),
  Challenge(
    'hoops.2',
    TankConfig.hoops(
      hoops: [Hoop(1.2, 5.0, color: 0), Hoop(4.8, 5.0, color: 2)],
      pieceColors: [0, 2, 0, 2],
    ),
    goal: 40,
  ),
  Challenge(
    'hoops.3',
    TankConfig.hoops(
      hoops: [Hoop(1.4, 5.4), Hoop(4.6, 5.4)],
      pieceColors: [0, 1, 2, 3],
      narrow: true,
      pressLimit: 70,
    ),
    goal: 40,
  ),
  Challenge(
    'hoops.4',
    TankConfig.hoops(
      hoops: [Hoop(1.2, 5.6), Hoop(3.0, 7.0), Hoop(4.8, 4.8)],
      pieceColors: [0, 1, 2, 3, 0, 1],
      pressLimit: 75,
    ),
    goal: 45,
  ),
  Challenge(
    'hoops.5',
    TankConfig.hoops(
      hoops: [
        Hoop(1.2, 5.4, color: 1),
        Hoop(3.0, 6.6),
        Hoop(4.8, 5.4, color: 3),
      ],
      pieceColors: [1, 3, 1, 3, 1, 3],
    ),
    goal: 45,
  ),
  Challenge(
    'hoops.6',
    TankConfig.hoops(
      hoops: [Hoop(1.2, 7.0), Hoop(3.0, 6.0), Hoop(4.8, 7.0)],
      pieceColors: [0, 1, 2, 3, 0, 1, 2, 3],
      pressLimit: 100,
    ),
    goal: 60,
  ),
  Challenge(
    'hoops.7',
    TankConfig.hoops(
      hoops: [
        Hoop(1.2, 4.6, color: 0),
        Hoop(3.0, 6.6, color: 1),
        Hoop(4.8, 5.5, color: 2),
      ],
      pieceColors: [0, 1, 2, 0, 1, 2],
    ),
    goal: 55,
  ),
  Challenge(
    'hoops.8',
    TankConfig.hoops(
      hoops: [Hoop(0.8, 5.0), Hoop(2.7, 6.4), Hoop(4.6, 5.4)],
      pieceColors: [0, 1, 2, 3, 0, 1],
      narrow: true,
      pressLimit: 60,
    ),
    goal: 35,
  ),
  Challenge(
    'fishing.1',
    TankConfig.fishing(
      lures: [Lure(1.2, 5.0), Lure(4.8, 5.0)],
      pieceColors: [0, 1, 2, 3],
      pressLimit: 70,
    ),
    goal: 40,
  ),
  Challenge(
    'fishing.2',
    TankConfig.fishing(
      lures: [Lure(1.2, 5.0, color: 0), Lure(4.8, 5.0, color: 2)],
      pieceColors: [0, 2, 0, 2],
    ),
    goal: 60,
  ),
  Challenge(
    'fishing.3',
    TankConfig.fishing(
      lures: [Lure(1.0, 4.2), Lure(3.0, 6.6), Lure(5.0, 5.4)],
      pieceColors: [0, 1, 2, 3, 0, 1],
      pressLimit: 70,
    ),
    goal: 40,
  ),
  Challenge(
    'fishing.4',
    TankConfig.fishing(
      lures: [
        Lure(1.2, 6.0, color: 1),
        Lure(3.0, 7.0),
        Lure(4.8, 6.0, color: 3),
      ],
      pieceColors: [1, 3, 1, 3, 1, 3],
    ),
    goal: 50,
  ),
  Challenge(
    'fishing.5',
    TankConfig.fishing(
      lures: [Lure(3.0, 7.2)],
      pieceColors: [0, 1, 2, 3],
      pressLimit: 115,
    ),
    goal: 70,
  ),
  Challenge(
    'fishing.6',
    TankConfig.fishing(
      lures: [
        Lure(1.2, 5.0, color: 0),
        Lure(3.0, 7.0, color: 1),
        Lure(4.8, 5.0, color: 2),
      ],
      pieceColors: [0, 1, 2, 0, 1, 2],
    ),
    goal: 55,
  ),
  Challenge(
    'fishing.7',
    TankConfig.fishing(
      lures: [Lure(0.8, 3.6), Lure(5.2, 6.8)],
      pieceColors: [0, 1, 2, 3, 0, 1],
      pressLimit: 105,
    ),
    goal: 60,
  ),
  Challenge(
    'fishing.8',
    TankConfig.fishing(
      lures: [
        Lure(0.8, 6.8, color: 3),
        Lure(2.6, 7.2, color: 0),
        Lure(5.2, 3.6, color: 1),
      ],
      pieceColors: [3, 0, 1, 3, 0, 1],
    ),
    goal: 55,
  ),
  Challenge(
    'coins.1',
    TankConfig.coins(
      banks: [Bank(1.8, 5.8), Bank(4.2, 5.8)],
      pieceColors: [0, 1, 2, 3],
      pressLimit: 85,
    ),
    goal: 50,
  ),
  Challenge(
    'coins.2',
    TankConfig.coins(
      banks: [Bank(1.8, 5.8, color: 0), Bank(4.2, 5.8, color: 2)],
      pieceColors: [0, 2, 0, 2],
    ),
    goal: 55,
  ),
  Challenge(
    'coins.3',
    TankConfig.coins(
      banks: [Bank(1.8, 6.4), Bank(4.2, 6.4)],
      pieceColors: [0, 1, 2, 3, 0, 1],
      balance: 2,
    ),
    goal: 50,
  ),
  Challenge(
    'coins.4',
    TankConfig.coins(
      banks: [Bank(2.2, 3.6), Bank(3.0, 7.2), Bank(3.8, 5.2)],
      pieceColors: [0, 1, 2, 3, 0, 1],
      pressLimit: 75,
    ),
    goal: 45,
  ),
  Challenge(
    'coins.5',
    TankConfig.coins(
      banks: [
        Bank(1.6, 6.0, color: 1),
        Bank(3.0, 7.2),
        Bank(4.4, 6.0, color: 3),
      ],
      pieceColors: [1, 3, 1, 3, 1, 3],
    ),
    goal: 40,
  ),
  Challenge(
    'coins.6',
    TankConfig.coins(
      banks: [Bank(1.6, 5.8), Bank(3.0, 7.0), Bank(4.4, 5.8)],
      pieceColors: [0, 1, 2, 3, 0, 1],
      balance: 1,
    ),
    goal: 60,
  ),
  Challenge(
    'coins.7',
    TankConfig.coins(
      banks: [
        Bank(1.6, 6.8, color: 0),
        Bank(3.0, 5.6, color: 1),
        Bank(4.4, 6.8, color: 2),
      ],
      pieceColors: [0, 1, 2, 0, 1, 2],
    ),
    goal: 50,
  ),
  Challenge(
    'coins.8',
    TankConfig.coins(
      banks: [Bank(3.0, 6.8)],
      pieceColors: [0, 1, 2, 3, 0, 1, 2, 3],
      pressLimit: 135,
    ),
    goal: 80,
  ),
];
