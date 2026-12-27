enum Toy { rings, hoops }

// World units are metres, y points up, origin is the tank's bottom-left corner.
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
