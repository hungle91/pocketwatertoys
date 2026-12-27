enum Toy { rings, hoops }

/// Where the tank of a round comes from.
enum Mode {
  free,
  daily;

  /// Names [toy] in this mode in storage and in routes, such as `rings.free`.
  String keyOf(Toy toy) => '${toy.name}.$name';
}

// World units are metres, y points up, origin is the tank's bottom-left corner.
// The limits in [TankConfig.valid] were measured with these sizes.
const tankW = 6.0, tankH = 9.0;
const nozzleX = [0.9, 5.1];
const ringHalf = 0.44, ringTube = 0.11, ballR = 0.25, pegR = 0.09;
const hoopHalf = 0.52, netDepth = 1.8, netBottomHalf = 0.38;

/// Floor profile, left to right. It slopes down to each nozzle so pieces
/// always drift back over a jet.
const floorLine = [
  (0.0, 0.35),
  (0.9, 0.15),
  (3.0, 0.7),
  (5.1, 0.15),
  (6.0, 0.35),
];

class Peg {
  const Peg(this.x, this.base, this.top);
  final double x, base, top;

  Map<String, Object?> toJson() => {'x': x, 'base': base, 'top': top};
}

/// A rim centred at (x, y) with a net hanging below it.
class Hoop {
  const Hoop(this.x, this.y);
  final double x, y;

  Map<String, Object?> toJson() => {'x': x, 'y': y};
}

/// One tank: a toy, where its targets are and the colour of each piece. The
/// sizes of the targets and of the tank are the constants above.
class TankConfig {
  const TankConfig.rings({required this.pegs, required this.pieceColors})
    : toy = Toy.rings,
      hoops = const [];

  const TankConfig.hoops({required this.hoops, required this.pieceColors})
    : toy = Toy.hoops,
      pegs = const [];

  /// The tank of free play.
  factory TankConfig.free(Toy toy) => switch (toy) {
    Toy.rings => freeRings,
    Toy.hoops => freeHoops,
  };

  final Toy toy;
  final List<Peg> pegs;
  final List<Hoop> hoops;

  /// One index into the piece palette for each piece.
  final List<int> pieceColors;

  int get pieceCount => pieceColors.length;

  /// Two tanks are the same tank when this is equal: a saved round keeps it.
  Map<String, Object?> toJson() => {
    'toy': toy.name,
    'pegs': [for (final peg in pegs) peg.toJson()],
    'hoops': [for (final hoop in hoops) hoop.toJson()],
    'pieceColors': pieceColors,
  };

  /// Whether a round on this tank can always be finished: no piece can wedge
  /// and the targets hold every piece. The limits were measured with a player
  /// who pumps at random.
  bool get valid => switch (toy) {
    Toy.rings => _validRings(pieceCount, pegs),
    Toy.hoops => _validHoops(pieceCount, hoops),
  };
}

/// [metres] in tenths of a metre, or null off the 0.1 m grid. The rules count
/// in tenths because 4.8 - 3.0 is less than 1.8 in doubles.
int? _tenths(double metres) {
  if (!metres.isFinite) return null;
  final tenths = (metres * 10).round();
  return (metres * 10 - tenths).abs() < 1e-6 ? tenths : null;
}

bool _validRings(int count, List<Peg> pegs) {
  if (count < 3 || count > 10 || pegs.isEmpty) return false;
  final places = <(int, int)>[];
  for (final peg in pegs) {
    final x = _tenths(peg.x), base = _tenths(peg.base), top = _tenths(peg.top);
    if (x == null || base == null || top == null) return false;
    // Lower, a peg is in the pile of rings at the start. Higher or nearer the
    // glass, no ring gets over it or one wedges beside it.
    if (x < 10 || x > 50 || base < 24 || base > 50) return false;
    // There the base of a peg is a ring's width from the glass, and a ring
    // lies wedged between the two.
    if (x == 17 || x == 43) return false;
    // A peg 0.8 tall holds two rings and each 0.2 more holds one more: a ring
    // too many may never leave a full peg. No taller peg was measured.
    final height = top - base;
    if (height < 4 + 2 * count || height > 24) return false;
    places.add((x, base));
  }
  for (final (i, (x, base)) in places.indexed) {
    for (final (otherX, otherBase) in places.skip(i + 1)) {
      // On two pegs that are close at about one height, the piles of rings
      // are a shelf narrower than a ring, and a ring lies on it for good.
      final apart = (x - otherX).abs(), step = (base - otherBase).abs();
      if (apart < 17 || apart < 22 && step < 16) return false;
    }
  }
  return true;
}

bool _validHoops(int count, List<Hoop> hoops) {
  // A net holds four balls and sometimes counts only three: one net is spare.
  if (count < 3 || count > 8 || 4 * hoops.length < count + 4) return false;
  final places = <int>[];
  for (final hoop in hoops) {
    final x = _tenths(hoop.x), y = _tenths(hoop.y);
    if (x == null || y == null) return false;
    // A ball wedges in a gap about as wide as itself: between the glass and a
    // net, or a rim and the lid. Lower, a net is in the pile of balls at the
    // start.
    final byGlass = x >= 7 && x <= 9 || x >= 51 && x <= 53;
    if (!byGlass && (x < 12 || x > 48)) return false;
    if (y < 46 || y > 80) return false;
    // A ball too many stays on a full net that is low in the middle.
    if (x >= 23 && x <= 37 && y < 60) return false;
    places.add(x);
  }
  for (final (i, x) in places.indexed) {
    // Closer, a ball wedges between two nets or rests on two rims.
    if (places.skip(i + 1).any((other) => (x - other).abs() < 18)) {
      return false;
    }
  }
  return true;
}

// Each peg is tall enough for all ten rings, each net deep enough for four balls.
const freeRings = TankConfig.rings(
  pegs: [Peg(2.0, 2.4, 4.8), Peg(4.1, 4.2, 6.6)],
  pieceColors: [0, 1, 2, 3, 4, 0, 1, 2, 3, 4],
);
// No gap beside a net is about as wide as a ball, which would wedge there, and
// the lowest net hangs clear of the balls at the start.
const freeHoops = TankConfig.hoops(
  hoops: [Hoop(1.2, 4.6), Hoop(3.0, 6.6), Hoop(4.8, 5.5)],
  pieceColors: [0, 1, 2, 3, 0, 1, 2, 3],
);
