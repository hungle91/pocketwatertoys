import 'tank_config.dart';

/// The day of [time] on the player's own clock, as yyyymmdd.
int dayKey(DateTime time) {
  final local = time.toLocal();
  return local.year * 10000 + local.month * 100 + local.day;
}

/// [day] (see [dayKey]) as a date, at noon, which no change of the clocks skips.
DateTime dateOf(int day) =>
    DateTime(day ~/ 10000, day ~/ 100 % 100, day % 100, 12);

/// The tank of [toy] on [day] (see [dayKey]): the same on every phone, and
/// from version 1.0 on the same for good.
TankConfig dailyConfig(Toy toy, int day) =>
    drawDaily(toy, day) ?? TankConfig.free(toy);

/// [dailyConfig] before its way out: null when a hundred draws gave no valid
/// tank.
TankConfig? drawDaily(Toy toy, int day) {
  // Written out, so that a change to the enum cannot change a day's tank.
  final salt = switch (toy) {
    Toy.rings => 1,
    Toy.hoops => 2,
    Toy.fishing => throw UnsupportedError('no daily tank of $toy'),
  };
  // shortcut: this product needs 64-bit ints, so a web build would draw other
  // tanks; mix the seed in 32 bits before there is one.
  final random = _Xorshift(day * 0x9E37_79B1 + salt * 0x85EB_CA6B);
  // The numbers of pieces and of targets are drawn once. A draw that fails
  // only moves the targets, so three pegs stay one day in three.
  final draw = switch (toy) {
    Toy.rings => _rings(random),
    Toy.hoops => _hoops(random),
    Toy.fishing => throw UnsupportedError('no daily tank of $toy'),
  };
  for (var i = 0; i < 100; i++) {
    final tank = draw();
    if (tank.valid) return tank;
  }
  return null;
}

// Every place is a whole number of tenths of a metre, divided once, so a
// tank's JSON is the same on every processor.

TankConfig Function() _rings(_Xorshift random) {
  final count = random.between(6, 10);
  final threePegs = random.next() % 3 == 2;
  Peg peg(int x, int base) => Peg(x / 10, base / 10, (base + 24) / 10);
  int low() => random.between(26, 34);
  int high() => random.between(42, 50);
  return () {
    final List<Peg> pegs;
    if (threePegs) {
      // Neighbours 1.7 apart need bases 1.6 apart: [TankConfig.valid] turns
      // down the draws where they are not.
      final highFirst = random.next() % 2 == 0;
      pegs = [
        peg(13, highFirst ? high() : low()),
        peg(30, highFirst ? low() : high()),
        peg(47, highFirst ? high() : low()),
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
        peg(13 + left, random.between(26, 50)),
        peg(47 - right, random.between(26, 50)),
      ];
    }
    return TankConfig.rings(
      pegs: pegs,
      pieceColors: [for (var i = 0; i < count; i++) i % 5],
    );
  };
}

TankConfig Function() _hoops(_Xorshift random) {
  final count = random.between(5, 8);
  double rim(int lowest) => random.between(lowest, 80) / 10;
  return () => TankConfig.hoops(
    hoops: [Hoop(1.2, rim(46)), Hoop(3.0, rim(60)), Hoop(4.8, rim(46))],
    pieceColors: [for (var i = 0; i < count; i++) i % 4],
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
}
