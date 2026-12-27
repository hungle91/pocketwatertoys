import 'dart:convert';
import 'dart:math' as math;

import 'package:forge2d/forge2d.dart';

import 'tank_config.dart';

// Feel constants: tune these on a real phone.
const _jetRise = 1 / 0.35; // jet strength gained per second while held
const _jetFall = 1 / 0.4;
const _airDrain = 1 / 1.6; // a full pump empties in 1.6 s
const _airRefill = 1 / 1.2;
const _jetSpeed = 7.0; // water speed at the nozzle, m/s
const _swirlGain = 8.0, _swirlTau = 1.8;
const _drag = 2.0; // how hard water drags a piece along, 1/s
const _ringHold = 0.4, _ballHold = 0.5; // seconds in place before it counts
const _landGap = 0.1; // seconds between landings, so each one is heard
const _softHit = 0.5, _hardHit = 3.0; // m/s: the first that counts, the loudest
const _hitGap = 0.08; // seconds between two hits of one kind

const _pegCategory = 2; // collision category of the peg shafts

class Pump {
  bool held = false;
  double air = 1, jet = 0;
}

class Piece {
  Piece(this.body, this.color);
  final Body body;
  final int color; // index into the piece palette
  bool scored = false;

  /// Scored, and at the end of its fall down the peg or the net.
  bool landed = false;
  double _inPlace = 0;
}

/// One sealed water tank: rigid pieces in Box2D, water as a velocity field
/// (two jets plus one tank-wide swirl) that drags the pieces along.
class TankSim {
  /// [saved] is what [save] returned for a round on the same tank. Throws a
  /// [FormatException] when it does not fit.
  TankSim(
    this.config, {
    this.onLand,
    this.onHit,
    this.onEmpty,
    Map<String, dynamic>? saved,
  }) {
    final count = config.pieceCount;
    final placed = <({Vector2 at, double angle, bool scored})>[];
    if (saved != null) {
      if (jsonEncode(saved['config']) != jsonEncode(config.toJson())) {
        throw const FormatException('not a round of this tank');
      }
      if (saved
          case {
            'time': final num time,
            'presses': final int presses,
            'pieces': final List<dynamic> list,
          }
          when list.length == count) {
        this.time = time.toDouble();
        this.presses = presses;
        // A round from before there were rules has no such field.
        _broken = saved['broken'] == true;
        for (final piece in list) {
          if (piece
              case {
                'x': final num x,
                'y': final num y,
                'angle': final num angle,
                'scored': final bool scored,
              }
              when x >= 0 && x <= tankW && y >= 0 && y <= tankH) {
            placed.add((
              at: Vector2(x.toDouble(), y.toDouble()),
              angle: angle.toDouble(),
              scored: scored,
            ));
          } else {
            throw FormatException('not a piece: $piece');
          }
        }
      } else {
        throw FormatException('not a round of $count pieces');
      }
    }

    final walls = world.createBody();
    _tank = world.createBody();
    void wall(
      Body body,
      double x1,
      double y1,
      double x2,
      double y2, [
      double r = 0.05,
      int category = 1,
    ]) {
      body.createShape(
        Capsule(center1: Vector2(x1, y1), center2: Vector2(x2, y2), radius: r),
        _surface()..filter = Filter(categoryBits: category),
      );
    }

    wall(walls, 0, 0, 0, tankH);
    wall(walls, tankW, 0, tankW, tankH);
    wall(walls, 0, tankH, tankW, tankH);
    for (var i = 0; i < floorLine.length - 1; i++) {
      final (x1, y1) = floorLine[i];
      final (x2, y2) = floorLine[i + 1];
      wall(_tank, x1, y1, x2, y2);
    }

    if (toy == Toy.rings) {
      for (final p in config.pegs) {
        wall(_tank, p.x, p.base, p.x, p.top, pegR, _pegCategory);
        wall(_tank, p.x - 0.5, p.base, p.x + 0.5, p.base, 0.07);
      }
    } else {
      final rim = config.rimHalf;
      for (final h in config.hoops) {
        final bottom = h.y - netDepth;
        wall(_tank, h.x - rim, h.y, h.x - netBottomHalf, bottom, 0.06);
        wall(_tank, h.x + rim, h.y, h.x + netBottomHalf, bottom, 0.06);
        wall(
          _tank,
          h.x - netBottomHalf,
          bottom,
          h.x + netBottomHalf,
          bottom,
          0.06,
        );
      }
    }

    // Stacked in three columns above the floor.
    const startX = [3.0, 1.3, 4.7];
    final rowGap = toy == Toy.rings ? 0.28 : 0.55;
    for (var i = 0; i < count; i++) {
      final was = placed.elementAtOrNull(i);
      final body = world.createBody(
        BodyDef(
          type: BodyType.dynamic,
          position: was?.at ?? Vector2(startX[i % 3], 1.3 + rowGap * (i ~/ 3)),
          rotation: Rot.fromAngle(was?.angle ?? 0),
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
        // Only a peg fits the hole: this bar stops other rings and the peg's
        // base from passing through. No density, so the ring tumbles the same.
        body.createShape(
          Capsule(
            center1: Vector2(-ringHalf, 0),
            center2: Vector2(ringHalf, 0),
            radius: ringTube,
          ),
          _surface()
            ..density = 0
            ..filter = Filter(maskBits: ~_pegCategory),
        );
      } else {
        body.createShape(Circle(radius: ballR), _surface());
      }
      final scored = was?.scored ?? false;
      pieces.add(
        Piece(body, config.pieceColors[i])
          ..scored = scored
          ..landed = scored,
      );
    }
  }

  final TankConfig config;
  Toy get toy => config.toy;

  /// Called when a scored piece lands; [allDone] when it was the last one.
  final void Function(bool allDone)? onLand;

  /// Called when two pieces meet, or a piece meets a peg, a net or the floor
  /// ([onTank]).
  /// [strength] is above 0, and 1 for the hardest hits. A scored piece that
  /// still falls is left out: [onLand] reports it.
  final void Function(bool onTank, double strength)? onHit;

  /// Called once per press, when a held pump runs out of air.
  final void Function()? onEmpty;
  // Late, so a rejected `saved` leaves no native world behind.
  late final world = World(
    gravity: Vector2(0, -10),
    definition: WorldDef(hitEventThreshold: _softHit),
  );
  late final Body _tank; // pegs, nets and floor, without the glass
  final pieces = <Piece>[];
  final pumps = [Pump(), Pump()];

  /// Tank-wide circulation; positive turns clockwise (up the left wall).
  double swirl = 0;
  double time = 0;
  int presses = 0;
  bool _broken = false;
  bool _clockRuns = false;
  double _sinceLanding = _landGap;
  final _sinceHit = {true: _hitGap, false: _hitGap}; // by onTank

  int get scored => pieces.where((p) => p.scored).length;
  int get landed => pieces.where((p) => p.landed).length;
  bool get done => scored == pieces.length;

  /// A rule of the tank was broken in this round. It stays so, and the round
  /// goes on as any other.
  bool get broken => _broken;

  /// The strongest jet that a held pump drives right now; 0 without air.
  double get push => pumps.fold(
    0,
    (most, p) => p.held && p.air > 0 ? math.max(most, p.jet) : most,
  );

  static ShapeDef _surface() => ShapeDef(
    material: SurfaceMaterial(friction: 0.15, restitution: 0.2),
    enableHitEvents: true,
  );

  void press(int pump) {
    if (!pumps[pump].held && !done) {
      presses++;
      if (config.pressLimit case final limit? when presses > limit) {
        _broken = true;
      }
    }
    pumps[pump].held = true;
    _clockRuns = true;
  }

  void release(int pump) => pumps[pump].held = false;

  /// Lets go of both pumps and stops the clock until the next press.
  void letGo() {
    release(0);
    release(1);
    _clockRuns = false;
  }

  /// The round and its tank as JSON. Water and speeds are left out: a round
  /// restored from this starts at rest.
  Map<String, Object?> save() => {
    'config': config.toJson(),
    'time': time,
    'presses': presses,
    'broken': broken,
    'pieces': [
      for (final p in pieces)
        {
          'x': p.body.position.x,
          'y': p.body.position.y,
          'angle': p.body.angle,
          'scored': p.scored,
        },
    ],
  };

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
        if (p.air == 0) onEmpty?.call();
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
    final falling = [
      for (final p in pieces)
        if (p.scored && !p.landed) (p, p.body.linearVelocity.y),
    ];
    world.step(dt);
    if (_clockRuns && !done) time += dt;
    _checkHits(dt);
    _checkLandings(falling, dt);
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

  /// The target that [piece] is in place on, or -1.
  int _target(Piece piece) {
    final c = piece.body.position;
    if (toy == Toy.hoops) {
      // 0.1 inside the rim. Written out for the wide rim: `hoopHalf - 0.1` is
      // another double, and the rounds of trace_test must stay as they were.
      final reach = config.narrow ? narrowHoopHalf - 0.1 : 0.42;
      return config.hoops.indexWhere(
        (h) =>
            (c.x - h.x).abs() < reach &&
            c.y < h.y - 0.15 &&
            c.y > h.y - netDepth,
      );
    }
    // Flat, with the peg between the ring's two sides. A ring on the peg can
    // slide 0.24 off centre; one resting beside it is at least 0.6 away.
    final flat = math.cos(piece.body.angle).abs() > 0.85;
    if (!flat) return -1;
    return config.pegs.indexWhere(
      (p) => (c.x - p.x).abs() < 0.35 && c.y > p.base && c.y < p.top - 0.2,
    );
  }

  void _checkHits(double dt) {
    final hardest = {true: 0.0, false: 0.0};
    for (final hit in world.contactEvents.hit) {
      final a = hit.shapeA.body, b = hit.shapeB.body;
      final met = pieces.where((p) => p.body == a || p.body == b);
      final onTank = a == _tank || b == _tank;
      if (met.length < 2 && !onTank) continue; // the glass
      if (met.any((p) => p.scored && !p.landed)) continue;
      hardest[onTank] = math.max(hardest[onTank]!, hit.approachSpeed);
    }
    for (final MapEntry(key: onTank, value: speed) in hardest.entries) {
      final since = _sinceHit[onTank]! + dt;
      final heard = speed > 0 && since >= _hitGap;
      _sinceHit[onTank] = heard ? 0 : since;
      if (heard) onHit?.call(onTank, math.min(1, speed / _hardHit));
    }
  }

  /// Nothing but gravity moves a scored piece, so one that does not gain speed
  /// downwards is held up by something. [falling] has the speeds before the
  /// step.
  void _checkLandings(List<(Piece, double)> falling, double dt) {
    _sinceLanding += dt;
    for (final (piece, before) in falling) {
      if (_sinceLanding < _landGap) return;
      final body = piece.body, speed = body.linearVelocity.y;
      final fall = world.gravity.y * body.gravityScale * dt;
      if (speed > -0.1 && speed - before > fall / 2) {
        piece.landed = true;
        _sinceLanding = 0;
        onLand?.call(landed == pieces.length);
      }
    }
  }

  void _checkScores(double dt) {
    final hold = toy == Toy.rings ? _ringHold : _ballHold;
    var scoredNow = false;
    for (final piece in pieces) {
      if (piece.scored) continue;
      final target = _target(piece);
      piece._inPlace = target >= 0 ? piece._inPlace + dt : 0;
      if (piece._inPlace >= hold) {
        piece.scored = scoredNow = true;
        final color = toy == Toy.rings
            ? config.pegs[target].color
            : config.hoops[target].color;
        if (color != null && color != piece.color) _broken = true;
      }
    }
    // After the loop, so two rings that score in one step are judged as one.
    if (config.balance case final most? when scoredNow) {
      final rings = List.filled(config.pegs.length, 0);
      for (final piece in pieces.where((p) => p.scored)) {
        rings[_pegOf(piece)]++;
      }
      if (rings.reduce(math.max) - rings.reduce(math.min) > most) {
        _broken = true;
      }
    }
  }

  /// The peg a scored ring is on. Read from where the ring is, so a restored
  /// round counts on from its scored rings.
  int _pegOf(Piece ring) {
    final x = ring.body.position.x;
    var nearest = 0;
    for (final (i, peg) in config.pegs.indexed) {
      if ((x - peg.x).abs() < (x - config.pegs[nearest].x).abs()) nearest = i;
    }
    return nearest;
  }

  void dispose() => world.destroy();
}
