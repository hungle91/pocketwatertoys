import 'challenges.dart';
import 'tank_config.dart';

/// The day of [time] on the player's own clock, as yyyymmdd.
int dayKey(DateTime time) {
  final local = time.toLocal();
  return local.year * 10000 + local.month * 100 + local.day;
}

/// [day] (see [dayKey]) as a date, at noon, which no change of the clocks skips.
DateTime dateOf(int day) =>
    DateTime(day ~/ 10000, day ~/ 100 % 100, day % 100, 12);

/// The tank of [toy] on [day] (see [dayKey]), with one rule: the same on every
/// phone, and from version 1.0 on the same for good, as is its goal.
RuledTank dailyTank(Toy toy, int day) =>
    drawDaily(toy, day) ?? challenges.firstWhere((c) => c.tank.toy == toy);

/// [dailyTank] before its way out: null when a hundred draws gave no valid
/// tank.
RuledTank? drawDaily(Toy toy, int day) {
  // The salt is written out, so that a change to the enum cannot change a
  // day's tank.
  final (salt, drawer) = switch (toy) {
    Toy.rings => (1, _rings),
    Toy.hoops => (2, _hoops),
    Toy.fishing => (3, _fishing),
    Toy.coins => (4, _coins),
  };
  // shortcut: this product needs 64-bit ints, so a web build would draw other
  // tanks; mix the seed in 32 bits before there is one.
  final random = _Xorshift(day * 0x9E37_79B1 + salt * 0x85EB_CA6B);
  // The rule and the numbers of pieces and of targets are drawn once. A draw
  // that fails only moves the targets, so three pegs stay one day in three.
  final draw = drawer(random);
  for (var i = 0; i < 100; i++) {
    final ruled = draw();
    if (ruled.tank.valid) return ruled;
  }
  return null;
}

// Every place is a whole number of tenths of a metre, divided once, so a
// tank's JSON is the same on every processor.
//
// A goal is about 1.5 times the presses of a careful simulated player. They
// follow the number of pieces, and hardly the places of the targets
// (docs/system-design.md, section 4.3).

/// About 2.5 times the presses of that player, in steps of five.
int _pressLimit(int goal) => (goal / 3).round() * 5;

RuledTank Function() _rings(_Xorshift random) {
  final rule = const [
    Rule.color,
    Rule.pressLimit,
    Rule.balance,
  ][random.next() % 3];
  final threePegs = random.next() % 3 == 2;
  final count = rule != Rule.color
      ? random.between(6, 10)
      : threePegs || random.next() % 2 == 0
      ? 6
      : 4;
  final colors = rule == Rule.color
      ? random.pick(threePegs ? 3 : 2, 5)
      : const [0, 1, 2, 3, 4];
  final goal = 40 + 5 * count;
  Peg peg(int i, int x, int base) => Peg(
    x / 10,
    base / 10,
    (base + 24) / 10,
    color: rule == Rule.color ? colors[i] : null,
  );
  int low() => random.between(26, 34);
  int high() => random.between(42, 50);
  return () {
    final List<Peg> pegs;
    if (threePegs) {
      // Neighbours 1.7 apart need bases 1.6 apart: [TankConfig.valid] turns
      // down the draws where they are not.
      final highFirst = random.next() % 2 == 0;
      pegs = [
        peg(0, 13, highFirst ? high() : low()),
        peg(1, 30, highFirst ? low() : high()),
        peg(2, 47, highFirst ? high() : low()),
      ];
    } else {
      // One of the 91 pairs of places from 1.3 to 4.7 that are at least 2.2
      // apart, each as likely as any other: the left peg is [left] steps in
      // from 1.3, and what is left of the number is the right peg's steps in
      // from 4.7.
      var right = random.next() % 91, left = 0;
      while (right >= 13 - left) {
        right -= 13 - left;
        left++;
      }
      pegs = [
        peg(0, 13 + left, random.between(26, 50)),
        peg(1, 47 - right, random.between(26, 50)),
      ];
    }
    return RuledTank(
      TankConfig.rings(
        pegs: pegs,
        pieceColors: [
          for (var i = 0; i < count; i++) colors[i % colors.length],
        ],
        pressLimit: rule == Rule.pressLimit ? _pressLimit(goal) : null,
        // With a difference of one, four times as many rounds come to where
        // every press breaks the rule.
        balance: rule == Rule.balance ? 2 : null,
      ),
      goal: goal,
    );
  };
}

RuledTank Function() _hoops(_Xorshift random) {
  final rule = const [
    Rule.color,
    Rule.pressLimit,
    Rule.narrow,
  ][random.next() % 3];
  final count = switch (rule) {
    Rule.color => random.next() % 2 == 0 ? 6 : 4,
    Rule.narrow => random.between(4, 6),
    _ => random.between(5, 8),
  };
  final colors = rule == Rule.color ? random.pick(2, 4) : const [0, 1, 2, 3];
  final goal =
      5 * count +
      switch (rule) {
        Rule.color => 10,
        Rule.narrow => 15,
        _ => 5,
      };
  double rim(int lowest, int highest) => random.between(lowest, highest) / 10;
  List<Hoop> narrow() {
    // [TankConfig.valid] turns down a hoop that is nearly at the glass.
    final middle = random.between(25, 27);
    final xs = [
      random.between(7, middle - 18),
      middle,
      random.between(middle + 18, 53),
    ];
    final mirrored = random.next() % 2 == 0;
    return [
      for (final (i, x) in (mirrored ? xs.reversed : xs).indexed)
        Hoop((mirrored ? 60 - x : x) / 10, rim(i == 1 ? 60 : 46, 70)),
    ];
  }

  return () => RuledTank(
    TankConfig.hoops(
      hoops: switch (rule) {
        Rule.narrow => narrow(),
        // The hoop in the middle takes every ball.
        Rule.color => [
          Hoop(1.2, rim(46, 80), color: colors[0]),
          Hoop(3.0, rim(60, 80)),
          Hoop(4.8, rim(46, 80), color: colors[1]),
        ],
        _ => [
          Hoop(1.2, rim(46, 80)),
          Hoop(3.0, rim(60, 80)),
          Hoop(4.8, rim(46, 80)),
        ],
      },
      pieceColors: [for (var i = 0; i < count; i++) colors[i % colors.length]],
      narrow: rule == Rule.narrow,
      pressLimit: rule == Rule.color ? null : _pressLimit(goal),
    ),
    goal: goal,
  );
}

RuledTank Function() _fishing(_Xorshift random) {
  final rule = const [Rule.color, Rule.pressLimit][random.next() % 2];
  final matched = rule == Rule.color;
  final count = matched
      ? (random.next() % 2 == 0 ? 6 : 4)
      : random.between(4, 6);
  final colors = matched ? random.pick(2, 4) : const [0, 1, 2, 3];
  final goal = 20 + 5 * count;
  // Higher, the fish that hang below the lid would hide the hook.
  double side() => random.between(35, 72) / 10;
  return () => RuledTank(
    TankConfig.fishing(
      // The lure in the middle takes every fish.
      lures: [
        Lure(
          random.between(6, 15) / 10,
          side(),
          color: matched ? colors[0] : null,
        ),
        Lure(random.between(25, 35) / 10, random.between(50, 72) / 10),
        Lure(
          random.between(45, 54) / 10,
          side(),
          color: matched ? colors[1] : null,
        ),
      ],
      pieceColors: [for (var i = 0; i < count; i++) colors[i % colors.length]],
      pressLimit: matched ? null : _pressLimit(goal),
    ),
    goal: goal,
  );
}

RuledTank Function() _coins(_Xorshift random) {
  final rule = const [
    Rule.color,
    Rule.pressLimit,
    Rule.balance,
  ][random.next() % 3];
  final matched = rule == Rule.color;
  final count = switch (rule) {
    Rule.color => random.next() % 2 == 0 ? 6 : 4,
    Rule.balance => random.between(6, 8),
    _ => random.between(5, 8),
  };
  final colors = matched ? random.pick(2, 4) : const [0, 1, 2, 3];
  final goal = 20 + 5 * count;
  // [TankConfig.valid] wants one from 5.6 up for each colour, and all of them
  // for a balance.
  final balanced = rule == Rule.balance;
  double slot({bool any = false}) =>
      random.between(balanced || matched && !any ? 56 : 40, 74) / 10;
  return () => RuledTank(
    TankConfig.coins(
      // The bank in the middle takes every coin.
      banks: [
        Bank(
          random.between(14, 18) / 10,
          slot(),
          color: matched ? colors[0] : null,
        ),
        Bank(3.0, slot(any: true)),
        Bank(
          random.between(42, 46) / 10,
          slot(),
          color: matched ? colors[1] : null,
        ),
      ],
      pieceColors: [for (var i = 0; i < count; i++) colors[i % colors.length]],
      pressLimit: rule == Rule.pressLimit ? _pressLimit(goal) : null,
      balance: balanced ? 2 : null,
    ),
    goal: goal,
  );
}

/// Marsaglia's xorshift32. `dart:math` does not promise the same numbers on
/// every platform and version.
class _Xorshift {
  _Xorshift(int seed) : _state = seed.toUnsigned(32) {
    if (_state == 0) _state = 1;
    // The first numbers still follow the seed closely.
    for (var i = 0; i < 8; i++) {
      next();
    }
  }

  int _state;

  int next() {
    _state ^= (_state << 13).toUnsigned(32);
    _state ^= _state >> 17;
    _state ^= (_state << 5).toUnsigned(32);
    return _state;
  }

  /// A whole number from [low] to [high].
  int between(int low, int high) => low + next() % (high - low + 1);

  /// [count] different numbers below [end].
  List<int> pick(int count, int end) {
    final left = [for (var i = 0; i < end; i++) i];
    return [
      for (var i = 0; i < count; i++) left.removeAt(next() % left.length),
    ];
  }
}
