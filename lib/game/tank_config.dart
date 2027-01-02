enum Toy { rings, hoops, fishing, coins }

/// Where the tank of a round comes from.
enum Mode {
  free,
  daily,
  challenge,
  lab,

  /// The daily tank of a day gone by.
  archive;

  /// Names [toy] in this mode in storage and in routes, such as `rings.free`.
  /// A challenge goes by `Challenge.key` instead.
  String keyOf(Toy toy) => '${toy.name}.$name';
}

// World units are metres, y points up, origin is the tank's bottom-left corner.
// The limits in [TankConfig.valid] were measured with these sizes.
const tankW = 6.0, tankH = 9.0;
const nozzleX = [0.9, 5.1];
const ringHalf = 0.44, ringTube = 0.11, ballR = 0.25, pegR = 0.09;

// The foot of a peg is a bar with round ends, [pegFootHalf] from its middle to
// the centre of each end.
const pegFootHalf = 0.5, pegFootR = 0.07;

const hoopHalf = 0.52, netDepth = 1.8, netBottomHalf = 0.38;

// A fish is a bar with round ends, [fishHalf] from its middle to the centre of
// each end. Its mouth is the tip of the end at +x.
const fishHalf = 0.3, fishR = 0.16, fishMouth = fishHalf + fishR;

// A coin seen edge-on is a bar with round ends, [coinHalf] from its middle to
// the centre of each end and [coinTip] to the tip of one.
const coinHalf = 0.3, coinR = 0.06, coinTip = coinHalf + coinR;

// A bank is a box below a roof with two slopes. Its slot is the ridge,
// [roofRise] above the eaves and [bankDepth] above the bottom. The first coin
// in it lies [bankFloor] above the bottom, and it has room for eight.
const bankHalf = 0.45, roofRise = 0.4, bankDepth = 1.7, bankFloor = 0.32;

/// Half the width of a narrow rim: the smallest of 0.44, 0.46 and 0.48 at
/// which a net still counts four balls. The net below it is as wide as ever.
const narrowHoopHalf = 0.46;

/// Floor profile, left to right. It slopes down to each nozzle so pieces
/// always drift back over a jet.
const floorLine = [
  (0.0, 0.35),
  (0.9, 0.15),
  (3.0, 0.7),
  (5.1, 0.15),
  (6.0, 0.35),
];

/// How hard the water of a tank drags a piece along, 1/s, unless the tank says
/// otherwise.
const normalDrag = 2.0;

/// The ends of what was measured. In thinner water the last piece may lie on
/// the floor for more than an hour; thicker water holds pieces up below the lid.
const thinnestDrag = 1.3, thickestDrag = 3.0;

class Peg {
  const Peg(this.x, this.base, this.top, {this.color});
  final double x, base, top;

  /// The only piece colour this peg is for; null is for every piece.
  final int? color;

  Map<String, Object?> toJson() => {
    'x': x,
    'base': base,
    'top': top,
    'color': ?color,
  };
}

/// A rim centred at (x, y) with a net hanging below it.
class Hoop {
  const Hoop(this.x, this.y, {this.color});
  final double x, y;

  /// The only piece colour this hoop is for; null is for every piece.
  final int? color;

  Map<String, Object?> toJson() => {'x': x, 'y': y, 'color': ?color};
}

/// A hook at (x, y), on a line from the lid. Not called a hook, which reads as
/// [Hoop].
class Lure {
  const Lure(this.x, this.y, {this.color});
  final double x, y;

  /// The only piece colour this lure is for; null is for every piece.
  final int? color;

  Map<String, Object?> toJson() => {'x': x, 'y': y, 'color': ?color};
}

/// A piggy bank with its slot at (x, y), the ridge of its roof.
class Bank {
  const Bank(this.x, this.y, {this.color});
  final double x, y;

  /// The only piece colour this bank is for; null is for every piece.
  final int? color;

  Map<String, Object?> toJson() => {'x': x, 'y': y, 'color': ?color};
}

/// One tank: a toy, where its targets are, the colour of each piece and the
/// rules of a round on it. The sizes of the targets and of the tank are the
/// constants above.
///
/// A rule only judges: a round that breaks one goes on as any other, and
/// `TankSim.broken` says so. A tank can have several rules, or none.
class TankConfig {
  const TankConfig.rings({
    required this.pegs,
    required this.pieceColors,
    this.pressLimit,
    this.balance,
    this.waterDrag = normalDrag,
  }) : toy = Toy.rings,
       hoops = const [],
       lures = const [],
       banks = const [],
       narrow = false;

  const TankConfig.hoops({
    required this.hoops,
    required this.pieceColors,
    this.pressLimit,
    this.narrow = false,
    this.waterDrag = normalDrag,
  }) : toy = Toy.hoops,
       pegs = const [],
       lures = const [],
       banks = const [],
       balance = null;

  const TankConfig.fishing({
    required this.lures,
    required this.pieceColors,
    this.pressLimit,
    this.waterDrag = normalDrag,
  }) : toy = Toy.fishing,
       pegs = const [],
       hoops = const [],
       banks = const [],
       balance = null,
       narrow = false;

  const TankConfig.coins({
    required this.banks,
    required this.pieceColors,
    this.pressLimit,
    this.balance,
    this.waterDrag = normalDrag,
  }) : toy = Toy.coins,
       pegs = const [],
       hoops = const [],
       lures = const [],
       narrow = false;

  /// The tank of free play.
  factory TankConfig.free(Toy toy) => switch (toy) {
    Toy.rings => freeRings,
    Toy.hoops => freeHoops,
    Toy.fishing => freeFishing,
    Toy.coins => freeCoins,
  };

  final Toy toy;
  final List<Peg> pegs;
  final List<Hoop> hoops;
  final List<Lure> lures;
  final List<Bank> banks;

  /// One index into the piece palette for each piece.
  final List<int> pieceColors;

  int get pieceCount => pieceColors.length;

  /// A tank has the targets of one toy.
  int get targetCount =>
      pegs.length + hoops.length + lures.length + banks.length;

  /// Rule: the round may have this many presses.
  final int? pressLimit;

  /// Rule of Ring Toss and Coin Drop: the pegs or banks with the most and the
  /// fewest scored pieces may be this many pieces apart.
  final int? balance;

  /// Rule of Water Hoops: every hoop has the narrow rim. The one rule that
  /// changes the tank and not only how a round is judged.
  final bool narrow;

  /// How thick the water is: more of it carries a piece along better and lets
  /// it sink more slowly. In 1/s.
  final double waterDrag;

  /// Half the width of the rim of every hoop.
  double get rimHalf => narrow ? narrowHoopHalf : hoopHalf;

  /// Two tanks are the same tank when this is equal: a saved round keeps it.
  /// A rule is written only when the tank has it, and the drag only when it is
  /// not the normal one, so other tanks keep the JSON they had before.
  Map<String, Object?> toJson() => {
    'toy': toy.name,
    'pegs': [for (final peg in pegs) peg.toJson()],
    'hoops': [for (final hoop in hoops) hoop.toJson()],
    'pieceColors': pieceColors,
    if (toy == Toy.fishing) 'lures': [for (final lure in lures) lure.toJson()],
    if (toy == Toy.coins) 'banks': [for (final bank in banks) bank.toJson()],
    'pressLimit': ?pressLimit,
    'balance': ?balance,
    if (narrow) 'narrow': true,
    if (waterDrag != normalDrag) 'waterDrag': waterDrag,
  };

  /// Whether a round on this tank can always be finished, and without
  /// breaking a rule: no piece can wedge, the targets hold every piece, and
  /// the rules leave a way. It does not say how hard that is. The limits were
  /// measured with a player who pumps at random.
  bool get valid {
    final limit = pressLimit;
    if (limit != null && limit < 1) return false;
    // Written so that it also turns down a drag that is not a number.
    if (!(waterDrag >= thinnestDrag && waterDrag <= thickestDrag)) return false;
    return switch (toy) {
      Toy.rings => _validRings(pieceColors, pegs, balance),
      Toy.hoops => _validHoops(pieceColors, hoops, narrow, waterDrag),
      Toy.fishing => _validFishing(pieceColors, lures),
      Toy.coins => _validCoins(pieceColors, banks, balance),
    };
  }
}

/// [metres] in tenths of a metre, or null off the 0.1 m grid. The rules count
/// in tenths because 4.8 - 3.0 is less than 1.8 in doubles.
int? _tenths(double metres) {
  if (!metres.isFinite) return null;
  final tenths = (metres * 10).round();
  return (metres * 10 - tenths).abs() < 1e-6 ? tenths : null;
}

bool _validRings(List<int> colors, List<Peg> pegs, int? balance) {
  final count = colors.length;
  if (count < 3 || count > 10 || pegs.isEmpty) return false;
  // Each ring has a peg that is for its colour.
  if (!colors.every(
    (color) => pegs.any((peg) => peg.color == null || peg.color == color),
  )) {
    return false;
  }
  // The colours of the pegs already say how many rings each one gets.
  if (balance != null &&
      (balance < 1 || pegs.length < 2 || pegs.any((p) => p.color != null))) {
    return false;
  }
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

bool _validHoops(
  List<int> colors,
  List<Hoop> hoops,
  bool narrow,
  double waterDrag,
) {
  final count = colors.length;
  // Narrow rims were measured in normal water only.
  if (narrow && waterDrag != normalDrag) return false;
  // A net holds four balls and sometimes counts only three: one net is spare.
  if (count < 3 || count > 8 || 4 * hoops.length < count + 4) return false;
  // So a net is good for three balls. Those of a colour that the nets for it
  // cannot take go to the nets for every colour.
  var room = 3 * hoops.where((hoop) => hoop.color == null).length;
  for (final color in colors.toSet()) {
    final balls = colors.where((c) => c == color).length;
    final own = 3 * hoops.where((hoop) => hoop.color == color).length;
    if (balls > own) room -= balls - own;
  }
  if (room < 0) return false;
  final places = <int>[];
  for (final hoop in hoops) {
    final x = _tenths(hoop.x), y = _tenths(hoop.y);
    if (x == null || y == null) return false;
    // A ball wedges in a gap about as wide as itself: between the glass and a
    // net, or a rim and the lid. Lower, a net is in the pile of balls at the
    // start.
    final byGlass = x >= 7 && x <= 9 || x >= 51 && x <= 53;
    if (!byGlass && (x < 12 || x > 48)) return false;
    // Thin water hardly ever carries a ball into a net by the glass.
    if (byGlass && waterDrag < normalDrag) return false;
    if (y < 46 || y > 80) return false;
    // A ball too many stays on a full net that is low in the middle.
    if (x >= 23 && x <= 37 && y < 60) return false;
    // In a narrow net the fourth ball lies in the mouth, above the line where
    // it counts, and there the water is too weak to lift it out.
    if (narrow && x >= 28 && x <= 32) return false;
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

bool _validFishing(List<int> colors, List<Lure> lures) {
  final count = colors.length;
  // There is a place below the lid for six fish.
  if (count < 3 || count > 6) return false;
  final places = <(int, int)>[];
  final near = <int?>[];
  for (final Lure(:x, :y, :color) in lures) {
    final left = _tenths(x), up = _tenths(y);
    if (left == null || up == null) return false;
    // What was measured: clear of the glass, the pile at the start and the lid.
    if (left < 5 || left > 55 || up < 30 || up > 80) return false;
    // Nothing in the tank holds a fish back, but in the still water of the
    // middle a mouth hardly ever stays at a hook.
    if (left <= 15 || left >= 45 || up >= 65) near.add(color);
    places.add((left, up));
  }
  for (final (i, (x, y)) in places.indexed) {
    for (final (otherX, otherY) in places.skip(i + 1)) {
      // Closer, a mouth is in reach of both, and the first one always takes
      // the fish.
      final dx = x - otherX, dy = y - otherY;
      if (dx * dx + dy * dy < 8 * 8) return false;
    }
  }
  return _eachHasOne(colors, near);
}

bool _validCoins(List<int> colors, List<Bank> banks, int? balance) {
  final count = colors.length;
  // A bank has room for eight coins.
  if (count < 3 || count > 8) return false;
  // As for the pegs.
  if (balance != null &&
      (balance < 1 || banks.length < 2 || banks.any((b) => b.color != null))) {
    return false;
  }
  final places = <(int, int)>[];
  final near = <int?>[];
  for (final Bank(:x, :y, :color) in banks) {
    final left = _tenths(x), up = _tenths(y);
    if (left == null || up == null) return false;
    // Nearer the glass, a bank stands over a jet and holds the coins down.
    // Lower, it is in the pile of coins at the start; higher, thin water hardly
    // ever lifts a coin over it.
    if (left < 14 || left > 46 || up < 36 || up > 74) return false;
    // On a lower one alone, a round takes too long, and for a balance coins
    // have to go into every bank.
    if (up >= 56) {
      near.add(color);
    } else if (balance != null) {
      return false;
    }
    places.add((left, up));
  }
  for (final (i, (x, y)) in places.indexed) {
    for (final (otherX, otherY) in places.skip(i + 1)) {
      // Closer, a coin wedges between two banks, unless one is well above the
      // other.
      if ((x - otherX).abs() < 12 && (y - otherY).abs() < 20) return false;
    }
  }
  return _eachHasOne(colors, near);
}

/// Whether each of [colors] has a target for it among those for [targets],
/// where null is a target for every colour.
bool _eachHasOne(List<int> colors, List<int?> targets) =>
    targets.contains(null) || colors.every(targets.contains);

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
// The lures hang at three heights; of six layouts this one took the player who
// pumps at random the shortest time.
const freeFishing = TankConfig.fishing(
  lures: [Lure(1.2, 5.0), Lure(3.0, 6.5), Lure(4.8, 4.0)],
  pieceColors: [0, 1, 2, 3, 0, 1],
);
// The banks stand between the nozzles, so that a jet lifts a coin past them.
// Of six such layouts this one had the shortest longest round of the player
// who pumps at random.
const freeCoins = TankConfig.coins(
  banks: [Bank(2.2, 3.6), Bank(3.0, 7.2), Bank(3.8, 5.2)],
  pieceColors: [0, 1, 2, 3, 0, 1, 2, 3],
);
