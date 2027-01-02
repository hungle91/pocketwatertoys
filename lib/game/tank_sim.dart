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
const _ringHold = 0.4, _ballHold = 0.5; // seconds in place before it counts
const _biteHold = 0.5, _biteReach = 0.35; // metres from the mouth to the hook
const _noseUp = 0.4; // how hard a fish turns its mouth upwards, m²/s²
const _slotHold = 0.25, _slotReach = 0.3; // metres from a coin's tip to a slot
const _upright = 0.9; // the sine of a coin's angle from which it stands
const _edgeUp = 0.2; // how hard a coin turns onto its edge, m²/s²
const _carrySpeed = 4.0,
    _carryTurn = 6.0; // m/s and rad/s of a scored fish or coin
const _rackDrop = 0.2; // from the lid to the mouth of a fish that hangs there
const _pullBack = 10.0; // m/s for each metre that a ring is over its peg
const _landGap = 0.1; // seconds between landings, so each one is heard
const _softHit = 0.5, _hardHit = 3.0; // m/s: the first that counts, the loudest
const _hitGap = 0.08; // seconds between two hits of one kind
const _nearMissShare =
    0.5; // the share of its time that a piece has to stay for one
const _nearMissGap = 1.0; // seconds between two near misses

// The last pieces of a round take the longest, so they get some help.
const _lastPieces = 2;
const _lastHold = 0.5; // the share of its time a fish or a coin has to stay
const _lastReach = 0.05; // metres farther from a hook or a slot
const _ringNudge = 1.5, _ballNudge = 2.5; // m/s² sideways, to a target below
const _nudgeBeside = 1.0,
    _nudgeBelow = 0.3,
    _nudgeAbove = 1.5; // metres from the top of the target
const _nudgeEase = 0.3; // metres from its middle, where the nudge gets weaker
const _netFull = 4, _narrowNetFull = 3; // balls in a net that counts no more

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

  /// Scored, and at the end of its fall down the peg or the net, of its way
  /// up to the lid or of its way down into the bank.
  bool landed = false;

  /// The lure that pulls this fish up, until it has landed; -1 before.
  int lure = -1;

  /// The bank that this coin went into; -1 before.
  int bank = -1;
  double _inPlace = 0;

  /// The target for its colour that this piece is in place on; -1 without one.
  int _on = -1;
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
    this.onNearMiss,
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

    switch (toy) {
      case Toy.rings:
        for (final p in config.pegs) {
          wall(_tank, p.x, p.base, p.x, p.top, pegR, _pegCategory);
          wall(
            _tank,
            p.x - pegFootHalf,
            p.base,
            p.x + pegFootHalf,
            p.base,
            pegFootR,
          );
        }
      case Toy.hoops:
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
      case Toy.fishing:
        // A lure is no body: nothing in this tank can hold a fish back.
        break;
      case Toy.coins:
        // Solid, and its slot is no gap: no coin gets in or wedges there.
        for (final b in config.banks) {
          final eaves = b.y - roofRise, bottom = b.y - bankDepth;
          _tank.createShape(
            Polygon([
              Vector2(b.x, b.y),
              Vector2(b.x + bankHalf, eaves),
              Vector2(b.x + bankHalf, bottom),
              Vector2(b.x - bankHalf, bottom),
              Vector2(b.x - bankHalf, eaves),
            ]),
            _surface(),
          );
        }
    }

    // Stacked in three columns above the floor.
    const startX = [3.0, 1.3, 4.7];
    final rowGap = switch (toy) {
      Toy.rings => 0.28,
      Toy.hoops => 0.55,
      Toy.fishing => 0.4,
      Toy.coins => 0.2,
    };
    for (var i = 0; i < count; i++) {
      final was = placed.elementAtOrNull(i);
      final scored = was?.scored ?? false;
      // A fish that was hooked hangs below the lid, wherever it was saved.
      final racked = scored && toy == Toy.fishing;
      final body = world.createBody(
        BodyDef(
          type: BodyType.dynamic,
          position: racked
              ? _rack(i)
              : was?.at ?? Vector2(startX[i % 3], 1.3 + rowGap * (i ~/ 3)),
          rotation: Rot.fromAngle(racked ? math.pi / 2 : was?.angle ?? 0),
          // Slightly denser than water: pieces sink slowly.
          gravityScale: switch (toy) {
            Toy.rings => 0.3,
            Toy.hoops => 0.22,
            Toy.fishing => 0.25,
            Toy.coins => 0.3,
          },
          angularDamping: 1.5,
        ),
      );
      switch (toy) {
        case Toy.rings:
          // A ring seen edge-on: two tube cross-sections with a hole between
          // them, so a peg can pass through.
          for (final x in [-ringHalf, ringHalf]) {
            body.createShape(
              Circle(radius: ringTube, center: Vector2(x, 0)),
              _surface(),
            );
          }
          // Only a peg fits the hole: this bar stops other rings and the peg's
          // base from passing through. No density, so the ring tumbles the
          // same.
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
        case Toy.hoops:
          body.createShape(Circle(radius: ballR), _surface());
        case Toy.fishing:
          body.createShape(
            Capsule(
              center1: Vector2(-fishHalf, 0),
              center2: Vector2(fishHalf, 0),
              radius: fishR,
            ),
            _surface(),
          );
          body.isEnabled = !racked;
        case Toy.coins:
          body.createShape(
            Capsule(
              center1: Vector2(-coinHalf, 0),
              center2: Vector2(coinHalf, 0),
              radius: coinR,
            ),
            _surface(),
          );
          body.isEnabled = !scored;
      }
      pieces.add(
        Piece(body, config.pieceColors[i])
          ..scored = scored
          ..landed = scored,
      );
    }
    if (toy == Toy.coins) {
      // A scored coin was saved where it lies: in the bank whose middle is the
      // nearest.
      final banks = config.banks;
      for (final coin in pieces.where((p) => p.scored)) {
        double off(Bank bank) => coin.body.position.distanceTo(
          Vector2(bank.x, bank.y - bankDepth / 2),
        );
        coin.bank = banks.indexOf(
          banks.reduce((a, b) => off(b) < off(a) ? b : a),
        );
      }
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

  /// Called when a piece leaves [target] after at least half of the time it
  /// has to stay there to score.
  final void Function(int target)? onNearMiss;

  /// Called once per press, when a held pump runs out of air.
  final void Function()? onEmpty;
  // Late, so a rejected `saved` leaves no native world behind.
  late final world = World(
    gravity: Vector2(0, -10),
    definition: WorldDef(hitEventThreshold: _softHit),
  );
  late final Body _tank; // pegs, nets, banks and floor, without the glass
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
  double _sinceNearMiss = _nearMissGap;

  int get scored => pieces.where((p) => p.scored).length;
  int get landed => pieces.where((p) => p.landed).length;
  bool get done => scored == pieces.length;

  /// Only the last pieces are left to score.
  bool get _ending => pieces.length - scored <= _lastPieces;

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
    'pieces': [for (var i = 0; i < pieces.length; i++) _savePiece(i)],
  };

  Map<String, Object?> _savePiece(int i) {
    final p = pieces[i];
    // A coin on its way down is saved where it will lie, flat in its bank:
    // the restored round reads its bank from there.
    final dropping = toy == Toy.coins && p.scored && !p.landed;
    final at = dropping ? _stack(i) : p.body.position;
    return {
      'x': at.x,
      'y': at.y,
      'angle': dropping ? 0.0 : p.body.angle,
      'scored': p.scored,
    };
  }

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
      if (piece.scored) {
        if (toy == Toy.rings) _keepOnPeg(piece);
        continue;
      }
      _pushByWater(piece);
      if (_ending) _nudgeToTarget(piece);
    }
    final falling = [
      for (final p in pieces)
        if (p.scored && !p.landed) (p, p.body.linearVelocity.y),
    ];
    world.step(dt);
    if (_clockRuns && !done) time += dt;
    _checkHits(dt);
    if (_carried) {
      _carry(dt);
    } else {
      _checkLandings(falling, dt);
    }
    _checkScores(dt);
  }

  void _pushByWater(Piece piece) {
    final b = piece.body;
    final c = b.position, v = b.linearVelocity;
    final w = b.angularVelocity, m = b.mass, drag = config.waterDrag;
    final double half;
    switch (toy) {
      case Toy.hoops:
        final (wx, wy) = water(c.x, c.y);
        b.applyForce(Vector2(drag * m * (wx - v.x), drag * m * (wy - v.y)));
        return;
      case Toy.rings:
        half = ringHalf;
      case Toy.fishing:
        half = fishHalf;
      case Toy.coins:
        half = coinHalf;
    }
    // Each end of a ring, a fish or a coin feels the water where it is, so
    // uneven flow tumbles it.
    for (final x in [-half, half]) {
      final p = b.worldPoint(Vector2(x, 0));
      final rx = p.x - c.x, ry = p.y - c.y;
      final (wx, wy) = water(p.x, p.y);
      b.applyForce(
        Vector2(
          drag * m / 2 * (wx - (v.x - w * ry)),
          drag * m / 2 * (wy - (v.y + w * rx)),
        ),
        point: p,
      );
    }
    // In still water a fish comes to stand on its tail. After the water, as
    // the rounds of trace_test have it.
    if (toy == Toy.fishing) b.applyTorque(_noseUp * m * math.cos(b.angle));
    // And a coin comes to stand on its edge, either end up.
    if (toy == Toy.coins) b.applyTorque(_edgeUp * m * math.sin(2 * b.angle));
  }

  /// Holds a scored [ring] down whose higher side comes above the top of its
  /// peg: the water still moves the other rings, and they would lift it off.
  void _keepOnPeg(Piece ring) {
    final body = ring.body, v = body.linearVelocity;
    final high = body.position.y + ringHalf * math.sin(body.angle).abs();
    final peg = _nearest([for (final p in config.pegs) p.x], body.position.x);
    final over = high - config.pegs[peg].top;
    if (over < 0) return;
    body
      ..linearVelocity = Vector2(v.x, math.min(v.y, -_pullBack * over))
      ..angularVelocity = 0;
  }

  /// A ring or a ball does not score late for want of time in place, as a fish
  /// or a coin does, but because it hardly ever gets to a target. So the water
  /// nudges a last one that is just above a target towards the middle of it, or
  /// of the nearest of them.
  void _nudgeToTarget(Piece piece) {
    final List<(double, double)> tops;
    final double nudge;
    switch (toy) {
      case Toy.rings:
        tops = [for (final peg in config.pegs) (peg.x, peg.top)];
        nudge = _ringNudge;
      case Toy.hoops:
        tops = [for (final hoop in config.hoops) (hoop.x, hoop.y)];
        nudge = _ballNudge;
      case Toy.fishing || Toy.coins:
        return;
    }
    final body = piece.body, c = body.position;
    double? way;
    for (final (i, (x, top)) in tops.indexed) {
      final beside = x - c.x, above = c.y - top;
      if (beside.abs() < (way?.abs() ?? _nudgeBeside) &&
          above > -_nudgeBelow &&
          above < _nudgeAbove &&
          _takes(i, piece)) {
        way = beside;
      }
    }
    if (way == null) return;
    final push = nudge * (way / _nudgeEase).clamp(-1, 1);
    body.applyForce(Vector2(push * body.mass, 0));
  }

  /// Whether [target] has room for [piece], and [piece] breaks no rule there.
  /// One that is in place is as good as scored.
  bool _takes(int target, Piece piece) {
    if (!_isFor(piece, target)) return false;
    final most = config.balance;
    if (toy != Toy.hoops && most == null) return true;
    final on = _scoredOn();
    for (final other in pieces) {
      if (other != piece && other._on >= 0) on[other._on]++;
    }
    if (toy == Toy.hoops) {
      return on[target] < (config.narrow ? _narrowNetFull : _netFull);
    }
    return on[target] + 1 - on.reduce(math.min) <= most!;
  }

  /// The target that [piece] is in place on, or -1.
  int _target(Piece piece) {
    final c = piece.body.position;
    switch (toy) {
      case Toy.fishing:
        final mouth = mouthOf(piece);
        for (final (i, lure) in config.lures.indexed) {
          final reach = _biteReach + (_helps(i, piece) ? _lastReach : 0);
          if (pulledBy(i) == null &&
              mouth.distanceTo(Vector2(lure.x, lure.y)) < reach) {
            return i;
          }
        }
        return -1;
      case Toy.coins:
        // On edge, with its lower tip at the slot.
        final up = math.sin(piece.body.angle);
        if (up.abs() < _upright) return -1;
        final tip = piece.body.worldPoint(
          Vector2(up > 0 ? -coinTip : coinTip, 0),
        );
        for (final (i, bank) in config.banks.indexed) {
          final reach = _slotReach + (_helps(i, piece) ? _lastReach : 0);
          if (tip.distanceTo(Vector2(bank.x, bank.y)) < reach) return i;
        }
        return -1;
      case Toy.hoops:
        // 0.1 inside the rim. Written out for the wide rim: `hoopHalf - 0.1`
        // is another double, and the rounds of trace_test must stay as they
        // were.
        final reach = config.narrow ? narrowHoopHalf - 0.1 : 0.42;
        return config.hoops.indexWhere(
          (h) =>
              (c.x - h.x).abs() < reach &&
              c.y < h.y - 0.15 &&
              c.y > h.y - netDepth,
        );
      case Toy.rings:
        // Flat, with the peg between the ring's two sides. A ring on the peg
        // can slide 0.24 off centre; one resting beside it is at least 0.6
        // away.
        final flat = math.cos(piece.body.angle).abs() > 0.85;
        if (!flat) return -1;
        return config.pegs.indexWhere(
          (p) => (c.x - p.x).abs() < 0.35 && c.y > p.base && c.y < p.top - 0.2,
        );
    }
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

  /// Nothing but gravity moves a scored piece during a step, so one that does
  /// not gain speed downwards is held up by something. [falling] has the speeds
  /// before the step.
  void _checkLandings(List<(Piece, double)> falling, double dt) {
    _sinceLanding += dt;
    for (final (piece, before) in falling) {
      if (_sinceLanding < _landGap) return;
      final body = piece.body, speed = body.linearVelocity.y;
      final fall = world.gravity.y * body.gravityScale * dt;
      if (speed > -0.1 && speed - before > fall / 2) _land(piece);
    }
  }

  /// Where fish [i] hangs once it is caught: each has its own place in a row
  /// below the lid, mouth up.
  Vector2 _rack(int i) => Vector2(
    tankW * (i + 0.5) / config.pieceCount,
    tankH - _rackDrop - fishMouth,
  );

  /// The mouth of [fish], the tip of its front end.
  Vector2 mouthOf(Piece fish) => fish.body.worldPoint(Vector2(fishMouth, 0));

  /// The fish on its way up from [lure], which takes no other one meanwhile.
  Piece? pulledBy(int lure) =>
      pieces.where((p) => p.scored && !p.landed && p.lure == lure).firstOrNull;

  /// [piece] is where it stays. The landings of one step are told
  /// [_landGap] apart.
  void _land(Piece piece) {
    piece.landed = true;
    _sinceLanding = 0;
    onLand?.call(landed == pieces.length);
  }

  /// Where coin [i] lies once it is in its bank: flat, on the coins that went
  /// in before it. Those are the ones below it, also while it still drops.
  Vector2 _stack(int i) {
    final coin = pieces[i], y = coin.body.position.y;
    var below = 0;
    for (final (j, other) in pieces.indexed) {
      final otherY = other.body.position.y;
      if (other.scored &&
          other.bank == coin.bank &&
          (otherY < y || otherY == y && j < i)) {
        below++;
      }
    }
    final Bank(:x, y: slot) = config.banks[coin.bank];
    return Vector2(x, slot - bankDepth + bankFloor + 2 * coinR * below);
  }

  /// Whether a scored piece leaves the physics and the sim carries it to its
  /// place: a fish to the lid, a coin into its bank.
  bool get _carried => toy == Toy.fishing || toy == Toy.coins;

  /// Carries each hooked fish to its place below the lid, and each coin that
  /// went into a slot to its place in the bank. Such a piece is out of the
  /// physics, so it is in no other one's way.
  void _carry(double dt) {
    _sinceLanding += dt;
    final fishing = toy == Toy.fishing;
    for (final (i, piece) in pieces.indexed) {
      if (!piece.scored || piece.landed) continue;
      final body = piece.body, to = fishing ? _rack(i) : _stack(i);
      final way = to - body.position, reach = _carrySpeed * dt;
      final rest = fishing ? math.pi / 2 : 0.0;
      final off = rest - body.angle;
      // The short way round to mouth up, or to flat.
      final turn = math.atan2(math.sin(off), math.cos(off));
      if (way.length > reach) {
        body.setTransform(
          body.position + way.normalized() * reach,
          Rot.fromAngle(
            body.angle + turn.clamp(-_carryTurn * dt, _carryTurn * dt),
          ),
        );
      } else if (_sinceLanding >= _landGap) {
        body.setTransform(to, Rot.fromAngle(rest));
        _land(piece);
      }
    }
  }

  /// Whether [piece], a fish or a coin, is one of the last and gets help at
  /// [target]. None where it would break a rule.
  bool _helps(int target, Piece piece) => _ending && _takes(target, piece);

  /// Seconds that [piece] has to stay in place on [target] to score.
  double _hold(Piece piece, int target) => switch (toy) {
    Toy.rings => _ringHold,
    Toy.hoops => _ballHold,
    Toy.fishing => _biteHold * (_helps(target, piece) ? _lastHold : 1),
    Toy.coins => _slotHold * (_helps(target, piece) ? _lastHold : 1),
  };

  /// How much of that time a piece has been in place on [target], from 0 to 1.
  /// 0 once it has scored, and for a piece of a colour the target is not for.
  double holdOn(int target) => pieces.fold(
    0,
    (most, p) => p._on == target
        ? math.max(most, math.min(1, p._inPlace / _hold(p, target)))
        : most,
  );

  bool _isFor(Piece piece, int target) {
    final color = switch (toy) {
      Toy.rings => config.pegs[target].color,
      Toy.hoops => config.hoops[target].color,
      Toy.fishing => config.lures[target].color,
      Toy.coins => config.banks[target].color,
    };
    return color == null || color == piece.color;
  }

  /// [piece] is in place on no target any more.
  void _checkNearMiss(Piece piece) {
    final target = piece._on;
    if (target < 0) return;
    if (piece._inPlace < _nearMissShare * _hold(piece, target)) return;
    // It did not leave: another fish took the hook.
    if (pulledBy(target) != null) return;
    if (_sinceNearMiss < _nearMissGap) return;
    _sinceNearMiss = 0;
    onNearMiss?.call(target);
  }

  void _checkScores(double dt) {
    _sinceNearMiss += dt;
    var scoredNow = false;
    for (final piece in pieces) {
      if (piece.scored) continue;
      final target = _target(piece);
      if (target < 0) _checkNearMiss(piece);
      piece._on = target >= 0 && _isFor(piece, target) ? target : -1;
      piece._inPlace = target >= 0 ? piece._inPlace + dt : 0;
      if (target >= 0 && piece._inPlace >= _hold(piece, target)) {
        piece.scored = scoredNow = true;
        piece._on = -1;
        if (!_isFor(piece, target)) _broken = true;
        if (toy == Toy.fishing) piece.lure = target;
        if (toy == Toy.coins) piece.bank = target;
        if (_carried) piece.body.isEnabled = false;
      }
    }
    // After the loop, so two pieces that score in one step are judged as one.
    if (config.balance case final most? when scoredNow) {
      final on = _scoredOn();
      if (on.reduce(math.max) - on.reduce(math.min) > most) {
        _broken = true;
      }
    }
  }

  /// How many scored pieces are on each peg or hoop, or in each bank. Read from
  /// where the pieces are, so a restored round counts on from them.
  List<int> _scoredOn() {
    if (toy == Toy.coins) {
      final on = List.filled(config.banks.length, 0);
      for (final coin in pieces.where((p) => p.scored)) {
        on[coin.bank]++;
      }
      return on;
    }
    final xs = [
      for (final peg in config.pegs) peg.x,
      for (final hoop in config.hoops) hoop.x,
    ];
    final on = List.filled(xs.length, 0);
    for (final piece in pieces.where((p) => p.scored)) {
      on[_nearest(xs, piece.body.position.x)]++;
    }
    return on;
  }

  /// Which of [xs] is nearest to [x].
  static int _nearest(List<double> xs, double x) {
    var nearest = 0;
    for (final (i, other) in xs.indexed) {
      if ((x - other).abs() < (x - xs[nearest]).abs()) nearest = i;
    }
    return nearest;
  }

  void dispose() => world.destroy();
}
