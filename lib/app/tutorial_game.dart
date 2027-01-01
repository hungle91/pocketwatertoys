import 'dart:math' as math;
import 'dart:ui';

import 'package:forge2d/forge2d.dart' show Vector2;

import '../game/tank_config.dart';
import '../game/tank_game.dart';
import '../game/tank_sim.dart';
import '../theme/tokens.dart';

/// What the tutorial tells the player, in order. Each of its four steps but the
/// last ends with a word of praise.
enum TutorialHint {
  hold(0),
  holdDone(0, praise: true),
  release(1),
  releaseDone(1, praise: true),
  stir(2),
  counter(2),
  counterDone(2, praise: true),
  aim(3);

  const TutorialHint(this.step, {this.praise = false});

  final int step;
  final bool praise;

  static const steps = 4;
}

// A pump held for a second makes a swirl of about 6.
const _swirls = 4.0, _calm = 1.0;

/// Follows what the player does in the tank and tells which hint to show. It
/// only watches: the pumps work the same all the time.
class Lesson {
  Lesson(this._sim);

  final TankSim _sim;

  var hint = TutorialHint.hold;

  /// The pump the hint is about.
  int? pump = 0;

  double _praised = 0;

  /// The player has pressed against the swirl.
  bool _countered = false;

  void update(double dt) {
    final pumps = _sim.pumps, swirl = _sim.swirl;
    final held = pumps.indexWhere((p) => p.held);
    switch (hint) {
      case TutorialHint.hold:
        if (held >= 0) pump = held;
        final empty = pumps.indexWhere((p) => p.air == 0);
        if (empty >= 0) {
          pump = empty;
          hint = TutorialHint.holdDone;
        }
      case TutorialHint.release:
        if (pumps[pump!].air == 1) hint = TutorialHint.releaseDone;
      case TutorialHint.stir:
        pump = math.max(0, held);
        if (swirl.abs() > _swirls) {
          _countered = false;
          hint = TutorialHint.counter;
        }
      case TutorialHint.counter:
        if (swirl.abs() < _calm) {
          hint = _countered ? TutorialHint.counterDone : TutorialHint.stir;
        } else {
          // The left pump makes the positive swirl.
          pump = swirl > 0 ? 1 : 0;
          if (pumps[pump!].held) _countered = true;
        }
      case TutorialHint.aim:
        pump = null;
      case TutorialHint.holdDone ||
          TutorialHint.releaseDone ||
          TutorialHint.counterDone:
        _praised += dt;
        if (_praised >= TutorialTokens.praiseSeconds) {
          _praised = 0;
          hint = TutorialHint.values[hint.index + 1];
        }
    }
  }
}

/// Ring Toss with three rings, and the hints of a [Lesson] drawn over it.
class TutorialGame extends TankGame {
  TutorialGame({
    required super.skin,
    super.decor,
    required this.onHint,
    super.onPress,
    super.onEmpty,
    super.onLand,
    super.onHit,
    super.onNearMiss,
    super.onStep,
  }) : super(tank);

  /// The free tank of Ring Toss with three rings, each of its own colour.
  static final tank = TankConfig.rings(
    pegs: freeRings.pegs,
    pieceColors: const [0, 1, 2],
  );

  /// Called when the hint has changed.
  final void Function() onHint;

  late final lesson = Lesson(sim);

  /// Ends the lesson and takes its drawings away. The water stays in play.
  void finish() => _over = true;
  bool _over = false;

  double _time = 0, _swirlTurn = 0;

  /// The ring and the peg that the path joins.
  (Piece, Peg)? _aim;

  final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final _fill = Paint();

  @override
  void update(double dt) {
    super.update(dt);
    if (_over) return;
    final before = lesson.hint;
    lesson.update(dt);
    if (lesson.hint != before) {
      _time = 0;
      onHint();
    }
    if (lesson.hint == TutorialHint.aim) _aim = _chooseAim();
    if (reduceMotion) return;
    _time += dt;
    _swirlTurn += sim.swirl * 0.2 * dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_over) return;
    canvas.save();
    canvas.clipRect(Rect.fromPoints(toCanvas(0, 0), toCanvas(tankW, tankH)));
    switch (lesson.hint) {
      case TutorialHint.hold || TutorialHint.holdDone:
        _risingArrows(canvas);
      case TutorialHint.stir || TutorialHint.counter:
        _swirlArrows(canvas);
      case TutorialHint.aim:
        _pathToPeg(canvas);
      default:
    }
    canvas.restore();
    final pump = lesson.pump;
    if (pump == null) return;
    _airRing(canvas, pump);
    // Only while there is still something to do.
    final held = sim.pumps[pump].held;
    switch (lesson.hint) {
      case TutorialHint.hold || TutorialHint.stir || TutorialHint.counter
          when !held:
        _hand(canvas, pump, pressing: true);
      case TutorialHint.release when held:
        _hand(canvas, pump, pressing: false);
      default:
    }
  }

  void _arrow(Canvas canvas, Offset at, double angle, double opacity) {
    final a = TutorialTokens.arrowSize * metre;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    canvas.drawPoints(
      PointMode.polygon,
      [Offset(-a / 2, -a), Offset(a / 2, 0), Offset(-a / 2, a)],
      _stroke
        ..strokeWidth = TutorialTokens.arrowWidth * metre
        ..color = AppColors.action.withValues(alpha: opacity),
    );
    canvas.restore();
  }

  /// The jets of the pumps, as strong as they are.
  void _risingArrows(Canvas canvas) {
    for (final (i, pump) in sim.pumps.indexed) {
      if (pump.jet == 0) continue;
      for (var n = 0; n < 4; n++) {
        final way = (_time * 0.8 + n / 4) % 1;
        _arrow(
          canvas,
          toCanvas(nozzleX[i], 0.8 + 5.5 * way),
          -math.pi / 2,
          pump.jet * (1 - way),
        );
      }
    }
  }

  /// Five arrows that go around with the swirl and fade as it calms.
  void _swirlArrows(Canvas canvas) {
    final way = sim.swirl.sign;
    final opacity = math.min(1.0, sim.swirl.abs() / _swirls);
    for (var n = 0; n < 5; n++) {
      // On the canvas y points down, so a growing angle turns clockwise.
      final a = _swirlTurn + n * 2 * math.pi / 5;
      final x = 2.1 * math.cos(a), y = 3.1 * math.sin(a);
      _arrow(
        canvas,
        toCanvas(tankW / 2 + x, tankH / 2 - 0.3 - y),
        math.atan2(way * 3.1 * math.cos(a), -way * 2.1 * math.sin(a)),
        opacity,
      );
    }
  }

  double _distance((Piece, Peg) pair) =>
      pair.$1.body.position.distanceTo(Vector2(pair.$2.x, pair.$2.top));

  /// The ring nearest to the top of a peg. It changes only for one that is much
  /// nearer, or the path would jump back and forth.
  (Piece, Peg) _chooseAim() {
    final pairs = [
      for (final piece in sim.pieces)
        for (final peg in config.pegs) (piece, peg),
    ];
    final best = pairs.reduce((a, b) => _distance(a) <= _distance(b) ? a : b);
    final now = _aim;
    return now == null || _distance(best) < 0.7 * _distance(now) ? best : now;
  }

  void _pathToPeg(Canvas canvas) {
    final glow = 0.75 + 0.25 * math.sin(_time * 6);
    for (final peg in config.pegs) {
      final side = toCanvas(TutorialTokens.pegGlow, 0) - toCanvas(0, 0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromPoints(
            toCanvas(peg.x, peg.top) - Offset(side.dx, side.dx),
            toCanvas(peg.x, peg.base) + Offset(side.dx, 0),
          ),
          Radius.circular(side.dx),
        ),
        _stroke
          ..strokeWidth = TutorialTokens.pegGlowWidth * metre
          ..color = AppColors.targetGlow.withValues(alpha: glow),
      );
    }
    final (ring, peg) = _aim ?? _chooseAim();
    final from = toCanvas(ring.body.position.x, ring.body.position.y);
    final to = toCanvas(peg.x, peg.top);
    final over = toCanvas(peg.x, math.max(ring.body.position.y, peg.top) + 2.5);
    _fill.color = AppColors.action;
    const dots = 12;
    for (var n = 0; n < dots; n++) {
      final t = (n + _time * 1.5 % 1) / dots;
      canvas.drawCircle(
        from * ((1 - t) * (1 - t)) + over * (2 * t * (1 - t)) + to * (t * t),
        TutorialTokens.pathDot * metre,
        _fill,
      );
    }
  }

  void _airRing(Canvas canvas, int pump) {
    final air = sim.pumps[pump].air;
    final r = pumpRadius;
    final ring = Rect.fromCircle(
      center: pumpCenter(pump) + Offset(0, r * PumpButtonTokens.baseDrop),
      radius: r * TutorialTokens.airRadius,
    );
    _stroke
      ..strokeWidth = TutorialTokens.airWidthDp
      ..color = AppColors.card;
    canvas.drawOval(ring, _stroke);
    if (air == 0) return;
    canvas.drawArc(
      ring,
      -math.pi / 2,
      2 * math.pi * air,
      false,
      _stroke
        ..color = air < TutorialTokens.airLow
            ? AppColors.danger
            : AppColors.action,
    );
  }

  /// Shows the press, or the release, over and over. Drawn for a button with a
  /// radius of 31, the finger tip at its centre.
  void _hand(Canvas canvas, int pump, {required bool pressing}) {
    final t = _time / TutorialTokens.handSeconds % 1;
    final double lift;
    if (reduceMotion) {
      lift = pressing ? 0 : 1;
    } else if (pressing) {
      lift = math.max(1 - t / 0.15, (t - 0.85) / 0.15).clamp(0, 1);
    } else {
      lift = ((t - 0.3) / 0.2).clamp(0, 1);
    }
    final at = pumpCenter(pump);
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(pumpRadius / 31);
    canvas.translate(4, 20 * lift);
    canvas.rotate(-0.25);
    canvas.drawPath(_handShape, _fill..color = AppColors.card);
    canvas.drawPath(
      _handShape,
      _stroke
        ..strokeWidth = 2
        ..color = AppColors.pieceOutline,
    );
    canvas.restore();
  }

  static final _handShape = Path()
    ..moveTo(-7, 0)
    ..arcToPoint(const Offset(7, 0), radius: const Radius.circular(7))
    ..relativeLineTo(0, 20)
    ..relativeLineTo(9, 0)
    ..relativeArcToPoint(const Offset(8, 8), radius: const Radius.circular(8))
    ..relativeLineTo(0, 14)
    ..relativeArcToPoint(
      const Offset(-12, 12),
      radius: const Radius.circular(12),
    )
    ..relativeLineTo(-18, 0)
    ..relativeArcToPoint(
      const Offset(-11, -7),
      radius: const Radius.circular(12),
    )
    ..relativeLineTo(-9, -17)
    ..relativeArcToPoint(const Offset(8, -6), radius: const Radius.circular(5))
    ..relativeLineTo(11, 8)
    ..close();
}
