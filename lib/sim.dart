import 'dart:math' as math;

import 'package:forge2d/forge2d.dart';

enum Toy { rings, hoops }

// World units are metres, y points up, origin is the tank's bottom-left corner.
const tankW = 6.0, tankH = 9.0;
const nozzleX = [0.9, 5.1];
const ringHalf = 0.44, ringTube = 0.11, ballR = 0.25;

class Peg {
  const Peg(this.x, this.base, this.top);
  final double x, base, top;
}

const pegs = [Peg(2.0, 2.4, 4.4), Peg(4.1, 4.2, 6.0)];
const hoopX = 3.0, hoopY = 5.4, hoopHalf = 0.52;
const netDepth = 1.65, netBottomHalf = 0.38;

/// Floor profile, left to right. It slopes down to each nozzle so pieces
/// always drift back over a jet.
const floorLine = [
  (0.0, 0.35),
  (0.9, 0.15),
  (3.0, 0.7),
  (5.1, 0.15),
  (6.0, 0.35),
];

// Feel constants: tune these on a real phone.
const _jetRise = 1 / 0.35; // jet strength gained per second while held
const _jetFall = 1 / 0.4;
const _airDrain = 1 / 1.6; // a full pump empties in 1.6 s
const _airRefill = 1 / 1.2;
const _jetSpeed = 7.0; // water speed at the nozzle, m/s
const _swirlGain = 8.0, _swirlTau = 1.8;
const _drag = 2.0; // how hard water drags a piece along, 1/s
const _ringHold = 0.4, _ballHold = 0.5; // seconds in place before it counts

class Pump {
  bool held = false;
  double air = 1, jet = 0;
}

class Piece {
  Piece(this.body, this.color);
  final Body body;
  final int color;
  bool scored = false;
  double _inPlace = 0;
}

/// One sealed water tank: rigid pieces in Box2D, water as a velocity field
/// (two jets plus one tank-wide swirl) that drags the pieces along.
class TankSim {
  TankSim(this.toy, {this.onScore}) {
    final walls = world.createBody();
    void wall(double x1, double y1, double x2, double y2, [double r = 0.05]) {
      walls.createShape(
        Capsule(center1: Vector2(x1, y1), center2: Vector2(x2, y2), radius: r),
        _surface(),
      );
    }

    wall(0, 0, 0, tankH);
    wall(tankW, 0, tankW, tankH);
    wall(0, tankH, tankW, tankH);
    for (var i = 0; i < floorLine.length - 1; i++) {
      final (x1, y1) = floorLine[i];
      final (x2, y2) = floorLine[i + 1];
      wall(x1, y1, x2, y2);
    }

    if (toy == Toy.rings) {
      for (final p in pegs) {
        wall(p.x, p.base, p.x, p.top, 0.09);
        wall(p.x - 0.5, p.base, p.x + 0.5, p.base, 0.07);
      }
    } else {
      final bottom = hoopY - netDepth;
      wall(hoopX - hoopHalf, hoopY, hoopX - netBottomHalf, bottom, 0.06);
      wall(hoopX + hoopHalf, hoopY, hoopX + netBottomHalf, bottom, 0.06);
      wall(hoopX - netBottomHalf, bottom, hoopX + netBottomHalf, bottom, 0.06);
    }

    const startX = [1.3, 3.0, 4.7];
    const colors = {
      Toy.rings: [0xFFFF5A5F, 0xFF8E5BEF, 0xFF2EC27E],
      Toy.hoops: [0xFFFF8A3D, 0xFF9BE564, 0xFFFFFFFF],
    };
    for (var i = 0; i < 3; i++) {
      final body = world.createBody(
        BodyDef(
          type: BodyType.dynamic,
          position: Vector2(startX[i], 1.6),
          // Slightly denser than water: pieces sink slowly.
          gravityScale: toy == Toy.rings ? 0.3 : 0.22,
          angularDamping: 1.5,
        ),
      );
      if (toy == Toy.rings) {
        // A ring seen edge-on: two tube cross-sections with a hole between
        // them, so a peg can pass through.
        for (final x in [-ringHalf, ringHalf]) {
          body.createShape(
            Circle(radius: ringTube, center: Vector2(x, 0)),
            _surface(),
          );
        }
      } else {
        body.createShape(Circle(radius: ballR), _surface());
      }
      pieces.add(Piece(body, colors[toy]![i]));
    }
  }

  final Toy toy;
  final void Function(bool allDone)? onScore;
  final world = World(gravity: Vector2(0, -10));
  final pieces = <Piece>[];
  final pumps = [Pump(), Pump()];

  /// Tank-wide circulation; positive turns clockwise (up the left wall).
  double swirl = 0;
  double time = 0;
  int presses = 0;

  int get scored => pieces.where((p) => p.scored).length;
  bool get done => scored == pieces.length;

  static ShapeDef _surface() =>
      ShapeDef(material: SurfaceMaterial(friction: 0.15, restitution: 0.2));

  void press(int pump) {
    if (!pumps[pump].held) presses++;
    pumps[pump].held = true;
  }

  void release(int pump) => pumps[pump].held = false;

  /// Water velocity at a point.
  (double, double) water(double x, double y) {
    final ax = math.pi * x / tankW, ay = math.pi * y / tankH;
    var vx = -swirl * math.pi / tankH * math.sin(ax) * math.cos(ay);
    var vy = swirl * math.pi / tankW * math.cos(ax) * math.sin(ay);
    for (var i = 0; i < 2; i++) {
      final jet = pumps[i].jet;
      if (jet == 0) continue;
      final spread = 0.55 + 0.12 * y;
      final dx = x - nozzleX[i];
      final v =
          jet *
          _jetSpeed *
          math.exp(-dx * dx / (2 * spread * spread)) /
          (1 + y / 4);
      vy += v;
      vx += v * (i == 0 ? 0.08 : -0.08); // jets lean toward the middle
    }
    return (vx, vy);
  }

  void step(double dt) {
    dt = math.min(dt, 1 / 30);
    for (final p in pumps) {
      if (p.held && p.air > 0) {
        p.jet = math.min(1, p.jet + _jetRise * dt);
        p.air = math.max(0, p.air - _airDrain * dt);
      } else {
        p.jet = math.max(0, p.jet - _jetFall * dt);
        if (!p.held) p.air = math.min(1, p.air + _airRefill * dt);
      }
    }
    swirl +=
        (_swirlGain * (pumps[0].jet - pumps[1].jet) - swirl / _swirlTau) * dt;

    for (final piece in pieces) {
      // A scored piece stays put: water no longer moves it.
      if (!piece.scored) _pushByWater(piece);
    }
    world.step(dt);
    if (presses > 0 && !done) time += dt;
    _checkScores(dt);
  }

  void _pushByWater(Piece piece) {
    final b = piece.body;
    final c = b.position, v = b.linearVelocity;
    final w = b.angularVelocity, m = b.mass;
    if (toy == Toy.hoops) {
      final (wx, wy) = water(c.x, c.y);
      b.applyForce(Vector2(_drag * m * (wx - v.x), _drag * m * (wy - v.y)));
      return;
    }
    // Each end of a ring feels the water where it is, so uneven flow tumbles it.
    for (final x in [-ringHalf, ringHalf]) {
      final p = b.worldPoint(Vector2(x, 0));
      final rx = p.x - c.x, ry = p.y - c.y;
      final (wx, wy) = water(p.x, p.y);
      b.applyForce(
        Vector2(
          _drag * m / 2 * (wx - (v.x - w * ry)),
          _drag * m / 2 * (wy - (v.y + w * rx)),
        ),
        point: p,
      );
    }
  }

  bool _inPlace(Piece piece) {
    final c = piece.body.position;
    if (toy == Toy.hoops) {
      return (c.x - hoopX).abs() < 0.42 &&
          c.y < hoopY - 0.15 &&
          c.y > hoopY - netDepth;
    }
    // Flat enough and centred enough that the peg must be inside the hole.
    final flat = math.cos(piece.body.angle).abs() > 0.85;
    return flat &&
        pegs.any(
          (p) => (c.x - p.x).abs() < 0.2 && c.y > p.base && c.y < p.top - 0.2,
        );
  }

  void _checkScores(double dt) {
    final hold = toy == Toy.rings ? _ringHold : _ballHold;
    for (final piece in pieces) {
      if (piece.scored) continue;
      piece._inPlace = _inPlace(piece) ? piece._inPlace + dt : 0;
      if (piece._inPlace >= hold) {
        piece.scored = true;
        onScore?.call(done);
      }
    }
  }

  void dispose() => world.destroy();
}
