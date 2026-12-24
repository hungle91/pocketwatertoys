import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'sim.dart';

const caseColors = {Toy.rings: Color(0xFFFFC93C), Toy.hoops: Color(0xFFFF7EA8)};
const buttonColors = {
  Toy.rings: Color(0xFFF2545B),
  Toy.hoops: Color(0xFF3D7DFF),
};

class _Bubble {
  _Bubble(this.x, this.y, this.r, this.phase);
  double x, y, age = 0;
  final double r, phase;
}

/// Draws one toy (case, tank, two pump buttons) and feeds touches to the sim.
class TankGame extends FlameGame {
  TankGame(this.toy);

  final Toy toy;
  late TankSim sim = _newSim();

  /// Pieces scored so far, and whether the round is over.
  final scored = ValueNotifier(0);
  final done = ValueNotifier(false);

  final _bubbles = <_Bubble>[];
  final _spawn = [0.0, 0.0];
  final _pointers = <int, int>{}; // pointer id -> pump index
  final _rnd = math.Random();

  // Layout, recomputed on resize. _s is pixels per metre.
  var _tank = Rect.zero;
  var _s = 1.0;
  final _water = Paint();
  final _fill = Paint();
  final _line = Paint()..style = PaintingStyle.stroke;

  TankSim _newSim() => TankSim(
    toy,
    onScore: (allDone) {
      scored.value = sim.scored;
      if (allDone) {
        done.value = true;
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    },
  );

  void restart() {
    sim.dispose();
    sim = _newSim();
    _bubbles.clear();
    _pointers.clear();
    scored.value = 0;
    done.value = false;
  }

  @override
  Color backgroundColor() => caseColors[toy]!;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    const pad = 14.0;
    final panel = math.max(130.0, size.y * 0.2);
    _s = math.min((size.x - 2 * pad) / tankW, (size.y - panel - pad) / tankH);
    _tank = Rect.fromLTWH(
      (size.x - tankW * _s) / 2,
      pad / 2,
      tankW * _s,
      tankH * _s,
    );
    _water.shader = Gradient.linear(
      _tank.topCenter,
      _tank.bottomCenter,
      const [Color(0xFF9FE8F5), Color(0xFF38B6E0), Color(0xFF1C7FC4)],
      [0, 0.55, 1],
    );
  }

  /// The whole lower panel is the touch target: left half, right half.
  void pointerDown(int pointer, Offset p) {
    if (p.dy < _tank.bottom) return;
    final pump = p.dx < size.x / 2 ? 0 : 1;
    _pointers[pointer] = pump;
    sim.press(pump);
    HapticFeedback.selectionClick();
  }

  void pointerUp(int pointer) {
    final pump = _pointers.remove(pointer);
    if (pump != null && !_pointers.containsValue(pump)) sim.release(pump);
  }

  @override
  void update(double dt) {
    super.update(dt);
    sim.step(dt);

    for (var i = 0; i < 2; i++) {
      _spawn[i] += sim.pumps[i].jet * 70 * dt;
      while (_spawn[i] >= 1 && _bubbles.length < 160) {
        _spawn[i] -= 1;
        _bubbles.add(
          _Bubble(
            nozzleX[i] + _rnd.nextDouble() * 0.4 - 0.2,
            0.3,
            0.04 + _rnd.nextDouble() * 0.09,
            _rnd.nextDouble() * 6,
          ),
        );
      }
    }
    for (final b in _bubbles) {
      final (wx, wy) = sim.water(b.x, b.y);
      b.age += dt;
      b.x += (wx + math.sin(b.age * 9 + b.phase) * 0.4) * dt;
      b.y += (wy * 0.9 + 1.2 + b.r * 6) * dt;
      b.x = b.x.clamp(0.1, tankW - 0.1);
    }
    _bubbles.removeWhere((b) => b.y > tankH - 0.12 || b.age > 7);
  }

  Offset _pt(double x, double y) =>
      Offset(_tank.left + x * _s, _tank.bottom - y * _s);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final s = _s;
    final glass = RRect.fromRectAndRadius(_tank, Radius.circular(0.35 * s));

    // Tank frame, then everything inside the glass.
    canvas.drawRRect(glass.inflate(5), _fill..color = const Color(0x33000000));
    canvas.save();
    canvas.clipRRect(glass);
    canvas.drawRect(_tank, _water);

    final floor = Path()..moveTo(_tank.left, _tank.bottom);
    for (final (x, y) in floorLine) {
      final p = _pt(x, y);
      floor.lineTo(p.dx, p.dy);
    }
    floor.lineTo(_tank.right, _tank.bottom);
    canvas.drawPath(floor, _fill..color = const Color(0xFFEAF6FA));
    for (final x in nozzleX) {
      canvas.drawCircle(
        _pt(x, 0.12),
        0.14 * s,
        _fill..color = const Color(0xFF5B6B7A),
      );
    }

    if (toy == Toy.rings) {
      for (final p in sim.pieces) {
        _ring(canvas, p, front: false);
      }
      _line.strokeCap = StrokeCap.round;
      for (final p in pegs) {
        _line
          ..color = const Color(0xFFFDF8EC)
          ..strokeWidth = 0.14 * s;
        canvas.drawLine(_pt(p.x - 0.5, p.base), _pt(p.x + 0.5, p.base), _line);
        _line.strokeWidth = 0.18 * s;
        canvas.drawLine(_pt(p.x, p.base), _pt(p.x, p.top), _line);
      }
      for (final p in sim.pieces) {
        _ring(canvas, p, front: true);
      }
    } else {
      for (final h in hoops) {
        _hoop(canvas, h, front: false);
      }
      for (final p in sim.pieces) {
        final c = p.body.position;
        final o = _pt(c.x, c.y);
        canvas.drawCircle(o, ballR * s, _fill..color = Color(p.color));
        canvas.drawCircle(
          o + Offset(-0.08 * s, -0.09 * s),
          0.07 * s,
          _fill..color = const Color(0x99FFFFFF),
        );
      }
      for (final h in hoops) {
        _hoop(canvas, h, front: true);
      }
    }

    _line
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = 1.2
      ..color = const Color(0xCCFFFFFF);
    _fill.color = const Color(0x40FFFFFF);
    for (final b in _bubbles) {
      final o = _pt(b.x, b.y);
      canvas.drawCircle(o, b.r * s, _fill);
      canvas.drawCircle(o, b.r * s, _line);
    }

    // Glass shine.
    final shine = Path()
      ..moveTo(_tank.left + 0.5 * s, _tank.top)
      ..lineTo(_tank.left + 1.5 * s, _tank.top)
      ..lineTo(_tank.left, _tank.top + 2.6 * s)
      ..lineTo(_tank.left, _tank.top + 0.9 * s)
      ..close();
    canvas.drawPath(shine, _fill..color = const Color(0x2EFFFFFF));
    canvas.restore();

    _buttons(canvas);
  }

  void _ring(Canvas canvas, Piece piece, {required bool front}) {
    final c = piece.body.position;
    final s = _s;
    canvas.save();
    final o = _pt(c.x, c.y);
    canvas.translate(o.dx, o.dy);
    canvas.rotate(-piece.body.angle);
    // The physics ring is edge-on; draw it tilted toward the viewer so the
    // hole is visible. The far half goes behind the peg, the near half in front.
    final oval = Rect.fromCenter(
      center: Offset.zero,
      width: 2 * ringHalf * s,
      height: 0.34 * s,
    );
    final color = Color(piece.color);
    _line
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = 2 * ringTube * s
      ..color = front
          ? color
          : Color.lerp(color, const Color(0xFF000000), 0.22)!;
    canvas.drawArc(oval, front ? 0 : math.pi, math.pi, false, _line);
    if (front) {
      _line
        ..strokeWidth = 0.05 * s
        ..color = const Color(0x80FFFFFF);
      canvas.drawArc(
        oval.shift(Offset(0, -0.05 * s)),
        0.5,
        math.pi - 1,
        false,
        _line,
      );
    }
    canvas.restore();
  }

  void _hoop(Canvas canvas, Hoop h, {required bool front}) {
    final s = _s;
    final rim = Rect.fromCenter(
      center: _pt(h.x, h.y),
      width: 2 * hoopHalf * s,
      height: 0.3 * s,
    );
    _line
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = 0.12 * s
      ..color = front ? const Color(0xFFE8452C) : const Color(0xFFB5341F);
    canvas.drawArc(rim, front ? 0 : math.pi, math.pi, false, _line);
    if (!front) return;
    // Net: strands from rim to a narrower bottom, with two cross bands.
    _line
      ..strokeWidth = 1.6
      ..color = const Color(0xD9FFFFFF);
    final bottom = h.y - netDepth;
    for (var i = 0; i <= 6; i++) {
      final t = i / 6 * 2 - 1;
      canvas.drawLine(
        _pt(h.x + t * hoopHalf, h.y - 0.02),
        _pt(h.x + t * netBottomHalf, bottom),
        _line,
      );
    }
    for (final t in [0.35, 0.7, 1.0]) {
      final half = hoopHalf + (netBottomHalf - hoopHalf) * t;
      canvas.drawLine(
        _pt(h.x - half, h.y - netDepth * t),
        _pt(h.x + half, h.y - netDepth * t),
        _line,
      );
    }
  }

  void _buttons(Canvas canvas) {
    final cy = (_tank.bottom + size.y) / 2;
    final r = math.min((size.y - _tank.bottom) * 0.36, size.x * 0.17);
    final color = buttonColors[toy]!;
    for (var i = 0; i < 2; i++) {
      final pump = sim.pumps[i];
      final c = Offset(size.x * (i == 0 ? 0.25 : 0.75), cy);
      canvas.drawCircle(
        c + Offset(0, r * 0.1),
        r,
        _fill..color = Color.lerp(color, const Color(0xFF000000), 0.35)!,
      );
      // The rubber cap sinks when held and stays flat until the air is back.
      final up = pump.held ? 0.0 : pump.air;
      final cap = c + Offset(0, r * 0.1 * (1 - up) - r * 0.06 * up);
      canvas.drawCircle(cap, r * (0.9 + 0.06 * up), _fill..color = color);
      canvas.drawCircle(
        cap + Offset(-r * 0.3, -r * 0.32),
        r * 0.2,
        _fill..color = Color.fromRGBO(255, 255, 255, 0.15 + 0.3 * up),
      );
    }
  }

  @override
  void onRemove() {
    sim.dispose();
    super.onRemove();
  }
}
