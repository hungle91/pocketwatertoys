import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../theme/decors.dart';
import '../theme/skins.dart';
import '../theme/tokens.dart';
import '../theme/toy_art.dart';
import 'tank_config.dart';
import 'tank_sim.dart';

class _Bubble {
  _Bubble(
    this.x,
    this.y,
    this.r,
    this.phase, {
    this.effect = false,
    this.vx = 0,
    this.vy = 0,
  });
  double x, y, age = 0;
  final double r, phase;

  /// Not from a pump.
  final bool effect;

  /// A speed of its own, which it soon loses.
  double vx, vy;
}

/// Draws one toy (case, tank, two pump buttons) and feeds touches to the sim.
class TankGame extends FlameGame {
  /// [saved] is a round from [TankSim.save]. One that does not fit, such as a
  /// round on another tank, is dropped and a new round starts. [random] places
  /// the bubbles; a test seeds it.
  TankGame(
    this.config, {
    required this.skin,
    this.decor = Decor.plain,
    Map<String, dynamic>? saved,
    this.onPress,
    this.onEmpty,
    this.onLand,
    this.onHit,
    this.onNearMiss,
    this.onStep,
    math.Random? random,
  }) : _rnd = random ?? math.Random() {
    _start(saved);
  }

  final TankConfig config;
  final Skin skin;

  /// Only looks: the sim does not know it.
  final Decor decor;
  late TankSim sim;

  final void Function()? onPress, onEmpty;
  final void Function(bool allDone)? onLand;
  final void Function(bool onTank, double strength)? onHit;
  final void Function()? onNearMiss;

  /// Called every frame, before the water moves on by [dt] seconds.
  final void Function(double dt)? onStep;

  /// Scored pieces that have landed, and whether all of them have.
  final scored = ValueNotifier(0);
  final done = ValueNotifier(false);

  /// What the round is judged by: its presses, and whether it broke a rule.
  final tally = ValueNotifier((presses: 0, broken: false));

  void _publish() => tally.value = (presses: sim.presses, broken: sim.broken);

  final _bubbles = <_Bubble>[];

  /// The pieces that have landed, and for how many seconds.
  final _sinceLanding = <Piece, double>{};

  /// How bright the light behind each target is, from 0 to 1, and how many
  /// seconds ago a near miss shook it.
  late final _lights = List.filled(config.targetCount, 0.0);
  late final _sinceShaken = List.filled(config.targetCount, double.infinity);

  /// Whether what is being drawn shows the effects of a landing, the lights and
  /// the shaking.
  bool _effects = false;
  final _spawn = [0.0, 0.0];
  final _pointers = <int, int>{}; // pointer id -> pump index, see also [_auto]
  final math.Random _rnd;

  // Layout, recomputed on resize. _s is pixels per metre.
  var _tank = Rect.zero;
  var _s = 1.0;
  Picture? _case, _mould;
  final _water = Paint();
  final _picture = Paint()..filterQuality = FilterQuality.medium;
  static final _tints = [for (final c in AppColors.pieces) _tint(c)];
  static final _farTints = [
    for (final c in AppColors.pieces) _tint(_side(c, front: false)),
  ];
  static final _darkTints = [
    for (final c in AppColors.pieces) _tint(_decorColor(c)),
  ];
  static Paint _tint(Color color) => Paint()
    ..filterQuality = FilterQuality.medium
    ..colorFilter = ColorFilter.mode(color, BlendMode.modulate);
  final _fill = Paint();
  final _line = Paint()..style = PaintingStyle.stroke;
  final _glow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // On a dome with the radius 1.
  late final _domeShade = Paint()
    ..shader = Gradient.radial(
      PumpButtonTokens.light,
      PumpButtonTokens.shadeRadius,
      [
        AppColors.shade.withValues(alpha: 0),
        AppColors.shade.withValues(alpha: PumpButtonTokens.shade),
      ],
      [PumpButtonTokens.shadeFrom, 1],
    );
  final _domeGloss = Paint()
    ..shader = Gradient.linear(
      PumpButtonTokens.gloss.topCenter,
      PumpButtonTokens.gloss.bottomCenter,
      [AppColors.gloss, AppColors.gloss.withValues(alpha: 0)],
    );

  TankSim _newSim([Map<String, dynamic>? saved]) => TankSim(
    config,
    saved: saved,
    onEmpty: onEmpty,
    onHit: onHit,
    onNearMiss: (target) {
      _sinceShaken[target] = 0;
      onNearMiss?.call();
    },
    onLand: (allDone) {
      _celebrate(allDone);
      scored.value = sim.landed;
      if (allDone) done.value = true;
      onLand?.call(allDone);
    },
  );

  /// The effects of a landing. The sim does not say which piece it was.
  void _celebrate(bool allDone) {
    for (final piece in sim.pieces.where((p) => p.landed)) {
      if (_sinceLanding.containsKey(piece)) continue;
      _sinceLanding[piece] = 0;
      final Vector2(:x, :y) = piece.body.position;
      _burst(TankTokens.burstBubbles, () {
        final way = Offset.fromDirection(2 * math.pi * _rnd.nextDouble());
        final speed = lerpDouble(
          TankTokens.burstSlow,
          TankTokens.burstFast,
          _rnd.nextDouble(),
        )!;
        return _bubble(
          x + way.dx * TankTokens.burstFrom,
          y + way.dy * TankTokens.burstFrom,
          effect: true,
          vx: way.dx * speed,
          vy: way.dy * speed,
        );
      });
    }
    if (!allDone) return;
    _burst(
      TankTokens.finaleBubbles,
      () => _bubble(
        tankW * _rnd.nextDouble(),
        TankTokens.nozzleTop,
        effect: true,
        vy: TankTokens.finaleFast * _rnd.nextDouble(),
      ),
    );
  }

  double get _bubbleShare => reduceMotion ? 0.5 : 1;

  _Bubble _bubble(
    double x,
    double y, {
    bool effect = false,
    double vx = 0,
    double vy = 0,
  }) => _Bubble(
    x,
    y,
    lerpDouble(TankTokens.bubbleMin, TankTokens.bubbleMax, _rnd.nextDouble())!,
    _rnd.nextDouble() * 6,
    effect: effect,
    vx: vx,
    vy: vy,
  );

  /// Adds [count] bubbles at once. The oldest ones make room for them, so that
  /// there is never more to draw than while both pumps run.
  void _burst(int count, _Bubble Function() make) {
    final share = _bubbleShare;
    for (var i = 0; i < count * share; i++) {
      _bubbles.add(make());
    }
    final over = _bubbles.length - (TankTokens.mostBubbles * share).round();
    if (over > 0) _bubbles.removeRange(0, over);
  }

  /// Halves the bubbles, and no piece pops and no target shakes; the water and
  /// the physics stay as they are.
  bool reduceMotion = false;

  /// Drawn in place of the plain water, once it is there. It has the shape of
  /// the tank. Whoever sets it disposes it.
  Image? backdrop;

  /// The picture of the pieces and targets of the toy (`ringsArt`, `hoopsArt`,
  /// `fishingArt`, `coinArt`). Without it the game draws them itself. Whoever sets it
  /// disposes it.
  Image? art;

  /// The picture of the floor; null for a floor in one colour.
  Image? floorPicture;

  int get bubbleCount => _bubbles.length;

  void _start(Map<String, dynamic>? saved) {
    try {
      sim = _newSim(saved);
    } on FormatException catch (e) {
      debugPrint('TankGame: the saved round was dropped: $e');
      sim = _newSim();
    }
    // Those of a saved round landed long ago.
    _sinceLanding
      ..clear()
      ..addEntries([
        for (final p in sim.pieces)
          if (p.landed) MapEntry(p, double.infinity),
      ]);
    scored.value = sim.landed;
    done.value = sim.done;
    _publish();
  }

  /// Drops the round for a new one, or for [saved] as in the constructor.
  void restart([Map<String, dynamic>? saved]) {
    sim.dispose();
    _bubbles.clear();
    _pointers.clear();
    _lights.fillRange(0, _lights.length, 0);
    _sinceShaken.fillRange(0, _sinceShaken.length, double.infinity);
    _start(saved);
  }

  @override
  Color backgroundColor() => skin.caseColor;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _tank = tankIn(size.toSize());
    _s = _tank.width / tankW;
    _water.shader = Gradient.linear(
      _tank.topCenter,
      _tank.bottomCenter,
      AppColors.water,
      AppColors.waterStops,
    );
    // Recorded once: they stay the same from frame to frame.
    final mould = PictureRecorder();
    _paintMould(Canvas(mould));
    _mould?.dispose();
    _mould = mould.endRecording();
    final recorder = PictureRecorder();
    decor.paintCase(
      Canvas(recorder),
      size.toSize(),
      skin,
      fade: DecorTokens.fade,
      cover: _tank.inflate(TankTokens.frameDp + MouldTokens.frame),
    );
    _case?.dispose();
    _case = recorder.endRecording();
  }

  /// Where the tank is in a game of [size]. The pumps have all the room below.
  static Rect tankIn(Size size) {
    const pad = Space.md;
    final panel = math.max(
      PumpPanelTokens.minHeight,
      size.height * PumpPanelTokens.heightFraction,
    );
    final s = math.min(
      (size.width - 2 * pad) / tankW,
      (size.height - panel - pad) / tankH,
    );
    return Rect.fromLTWH(
      (size.width - tankW * s) / 2,
      pad,
      tankW * s,
      tankH * s,
    );
  }

  /// The whole lower panel is the touch target: left half, right half.
  void pointerDown(int pointer, Offset p) {
    if (p.dy < _tank.bottom) return;
    _hold(pointer, p.dx < size.x / 2 ? 0 : 1);
  }

  /// The pointer id of a pump held by [pressUntilEmpty]. Real ids are positive.
  static int _auto(int pump) => -1 - pump;

  /// One press that lasts until the air is gone, for a player whose screen
  /// reader or voice control cannot hold a button.
  void pressUntilEmpty(int pump) {
    if (!sim.pumps[pump].held) _hold(_auto(pump), pump);
  }

  void _hold(int pointer, int pump) {
    _pointers[pointer] = pump;
    if (!sim.pumps[pump].held) onPress?.call();
    sim.press(pump);
    _publish();
  }

  void pointerUp(int pointer) {
    final pump = _pointers.remove(pointer);
    if (pump != null && !_pointers.containsValue(pump)) sim.release(pump);
  }

  /// Lets go of both pumps, even under a finger that is still down, and stops
  /// the clock until the next press.
  void letGo() {
    _pointers.clear();
    sim.letGo();
  }

  @override
  void update(double dt) {
    super.update(dt);
    // First, so that `dt` is not counted against what this step reports.
    onStep?.call(dt);
    _sinceLanding.updateAll((_, since) => since + dt);
    sim.step(dt);
    _publish();
    for (var i = 0; i < 2; i++) {
      if (sim.pumps[i].air == 0) pointerUp(_auto(i));
    }
    final dimmed = dt / _seconds(Motion.base.$1);
    for (var i = 0; i < _lights.length; i++) {
      _lights[i] = math.max(sim.holdOn(i), _lights[i] - dimmed);
      _sinceShaken[i] += dt;
    }

    final share = _bubbleShare;
    for (var i = 0; i < 2; i++) {
      _spawn[i] += sim.pumps[i].jet * 70 * share * dt;
      while (_spawn[i] >= 1 &&
          _bubbles.length < TankTokens.mostBubbles * share) {
        _spawn[i] -= 1;
        _bubbles.add(
          _bubble(
            nozzleX[i] +
                (_rnd.nextDouble() * 2 - 1) * TankTokens.nozzleHoleHalf,
            TankTokens.nozzleTop,
          ),
        );
      }
    }
    final calm = math.exp(-dt / TankTokens.bubbleCalm);
    for (final b in _bubbles) {
      final (wx, wy) = sim.water(b.x, b.y);
      b.age += dt;
      b.x += (wx + b.vx + math.sin(b.age * 9 + b.phase) * 0.4) * dt;
      b.y += (wy * 0.9 + b.vy + 1.2 + b.r * 6) * dt;
      b.vx *= calm;
      b.vy *= calm;
      b.x = b.x.clamp(0.1, tankW - 0.1);
    }
    _bubbles.removeWhere((b) => b.y > tankH - 0.12 || b.age > 7);
  }

  /// Outline of everything in the water. It is drawn inside the physical size,
  /// so stacked rings still touch and their holes stay open.
  double get _outline =>
      math.max(TankTokens.outlineMinDp, TankTokens.outlineWidth * _s);

  Offset _pt(double x, double y) =>
      Offset(_tank.left + x * _s, _tank.bottom - y * _s);

  /// Where a point of the tank is on the canvas, and how long a metre is.
  Offset toCanvas(double x, double y) => _pt(x, y);
  double get metre => _s;

  double get pumpRadius =>
      math.min((size.y - _tank.bottom) * 0.36, size.x * 0.17);
  Offset pumpCenter(int pump) =>
      Offset(size.x * (pump == 0 ? 0.25 : 0.75), (_tank.bottom + size.y) / 2);

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.drawPicture(_case!);
    renderToy(canvas, effects: true);
  }

  /// [render] without the print on the case and without [effects], for a
  /// picture that has the case to itself.
  void renderToy(Canvas canvas, {bool effects = false}) {
    _effects = effects;
    final s = _s;
    final glass = RRect.fromRectAndRadius(
      _tank,
      Radius.circular(TankTokens.glassRadius * s),
    );

    canvas.drawPicture(_mould!);
    // Tank frame, then everything inside the glass.
    canvas.drawRRect(
      glass.inflate(TankTokens.frameDp),
      _fill..color = AppColors.tankFrame,
    );
    canvas.save();
    canvas.clipRRect(glass);
    if (backdrop case final picture?) {
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        _tank,
        _picture,
      );
    } else {
      canvas.drawRect(_tank, _water);
    }

    final floor = Path()..moveTo(_tank.left, _tank.bottom);
    final start = _pt(floorLine.first.$1, floorLine.first.$2);
    floor.lineTo(start.dx, start.dy);
    for (var i = 1; i < floorLine.length - 1; i++) {
      final (x, y) = floorLine[i];
      final corner = _pt(x, y);
      Offset toward((double, double) next) => Offset.lerp(
        corner,
        _pt(next.$1, next.$2),
        TankTokens.floorRound / (next.$1 - x).abs(),
      )!;
      final from = toward(floorLine[i - 1]), to = toward(floorLine[i + 1]);
      floor
        ..lineTo(from.dx, from.dy)
        ..quadraticBezierTo(corner.dx, corner.dy, to.dx, to.dy);
    }
    final end = _pt(floorLine.last.$1, floorLine.last.$2);
    floor
      ..lineTo(end.dx, end.dy)
      ..lineTo(_tank.right, _tank.bottom);
    // Before the floor, which hides their feet.
    for (final x in nozzleX) {
      _nozzle(canvas, x);
    }
    if (floorPicture case final picture?) {
      canvas.save();
      canvas.clipPath(floor);
      canvas.drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        Rect.fromLTRB(
          _tank.left,
          _tank.bottom - _tank.width / floorArtSize.aspectRatio,
          _tank.right,
          _tank.bottom,
        ),
        _picture,
      );
      canvas.restore();
    } else {
      canvas.drawPath(floor, _fill..color = AppColors.tankFloor);
    }

    switch (config.toy) {
      case Toy.rings:
        _drawRings(canvas);
      case Toy.hoops:
        _drawHoops(canvas);
      case Toy.fishing:
        _drawFishing(canvas);
      case Toy.coins:
        _drawCoins(canvas);
    }

    _line
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = TankTokens.bubbleRimDp
      ..color = AppColors.bubbleRim;
    _fill.color = AppColors.bubble;
    for (final b in _bubbles) {
      if (b.effect && !effects) continue;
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
    canvas.drawPath(shine, _fill..color = AppColors.glassShine);
    canvas.restore();

    _buttons(canvas);
  }

  /// The relief of the case: a raised frame around the tank, a plate below it
  /// and a well around each pump. The frame is lit from the upper left, the rest
  /// from above. Only the frame, which has no text and no pump beside it, has
  /// dark sides.
  void _paintMould(Canvas canvas) {
    final light = AppColors.gloss, plastic = skin.caseColor;
    Paint line(Rect box, double from, double to, [double width = 1]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = Gradient.linear(box.topCenter, box.bottomCenter, [
        light.withValues(alpha: from),
        light.withValues(alpha: to),
      ]);

    final frame = RRect.fromRectAndRadius(
      _tank,
      Radius.circular(TankTokens.glassRadius * _s),
    ).inflate(TankTokens.frameDp + MouldTokens.frame);

    final plate = RRect.fromLTRBR(
      MouldTokens.plateInset,
      frame.bottom + Space.xs,
      size.x - MouldTokens.plateInset,
      size.y,
      const Radius.circular(MouldTokens.plateRadius),
    );
    // Gone where the print is, above the plain safe area.
    final lit = Rect.fromLTRB(
      plate.left,
      plate.top,
      plate.right,
      plate.bottom - DecorTokens.fade / 2,
    );
    canvas.drawRRect(
      plate,
      line(lit, MouldTokens.plateLight, 0)..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      plate,
      line(lit, MouldTokens.edgeLight, 0, MouldTokens.edge),
    );
    for (var i = 0; i < 2; i++) {
      final center =
          pumpCenter(i) + Offset(0, pumpRadius * PumpButtonTokens.baseDrop);
      final well = Rect.fromCircle(
        center: center,
        radius: pumpRadius * MouldTokens.well,
      );
      canvas.drawOval(well, Paint()..color = plastic);
      canvas.drawOval(
        well,
        line(well, 0, MouldTokens.wellLight, MouldTokens.edge),
      );
    }

    canvas.drawRRect(
      frame.shift(const Offset(0, MouldTokens.shadowDrop)),
      Paint()
        ..color = AppColors.pieceOutline.withValues(alpha: MouldTokens.shadow)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          MouldTokens.shadowBlur,
        ),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..shader = Gradient.linear(
          frame.outerRect.topLeft,
          frame.outerRect.bottomRight,
          [
            Color.lerp(plastic, light, MouldTokens.frameLight)!,
            plastic,
            Color.lerp(plastic, AppColors.shade, MouldTokens.frameDark)!,
          ],
          [0, 0.5, 1],
        ),
    );
  }

  /// A short pipe with a lip around its mouth, seen a little from above.
  void _nozzle(Canvas canvas, double x) {
    const pipe = TankTokens.nozzlePipeHalf, lip = TankTokens.nozzleLipHalf;
    const top = TankTokens.nozzleTop, foot = TankTokens.nozzleFoot;
    const under = top - TankTokens.nozzleLipHeight;
    const lipTilt = lip * TankTokens.nozzleTilt;
    const gap = TankTokens.nozzleGlossGap;
    Rect oval(double y, double half) => Rect.fromCenter(
      center: _pt(x, y),
      width: 2 * half * _s,
      height: 2 * half * TankTokens.nozzleTilt * _s,
    );
    Path tube(double from, double to, double half) => Path()
      ..addArc(oval(to, half), math.pi, math.pi)
      ..arcTo(oval(from, half), 0, math.pi, false)
      ..close();

    _line
      ..color = AppColors.pieceOutline
      ..strokeWidth = _outline;
    void part(Path path, Color color) {
      canvas.drawPath(path, _fill..color = color);
      canvas.drawPath(path, _line);
    }

    void gloss(double from, double to, double half) {
      final middle = x - half * TankTokens.nozzleGlossX;
      final side = half * TankTokens.nozzleGlossWidth / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromPoints(_pt(middle - side, to), _pt(middle + side, from)),
          Radius.circular(side * _s),
        ),
        _fill..color = AppColors.gloss.withValues(alpha: 0.45),
      );
    }

    part(tube(foot, under, pipe), AppColors.nozzle);
    gloss(foot, under - lipTilt - gap, pipe);
    part(tube(under, top, lip), AppColors.nozzle);
    gloss(under - gap, top - lipTilt, lip);
    part(Path()..addOval(oval(top, lip)), AppColors.nozzleLip);
    part(
      Path()..addOval(oval(top, TankTokens.nozzleHoleHalf)),
      AppColors.pieceOutline,
    );
  }

  /// `canvas.save()` with the size that [piece] has now: it pops when it lands.
  void _saveSized(Canvas canvas, Piece piece) {
    canvas.save();
    final (duration, curve) = Motion.pop;
    final t = (_sinceLanding[piece] ?? double.infinity) / _seconds(duration);
    if (!_effects || reduceMotion || t >= 1) return;
    // A fish hangs by its mouth.
    final at = config.toy == Toy.fishing
        ? sim.mouthOf(piece)
        : piece.body.position;
    final o = _pt(at.x, at.y);
    canvas
      ..translate(o.dx, o.dy)
      ..scale(lerpDouble(TankTokens.popFrom, 1, curve.transform(t))!)
      ..translate(-o.dx, -o.dy);
  }

  static double _seconds(Duration duration) =>
      duration.inMilliseconds / Duration.millisecondsPerSecond;

  /// `canvas.save()` with target [i] where a near miss has shaken it to.
  void _saveShaken(Canvas canvas, int i) {
    canvas.save();
    final t = _sinceShaken[i] / _seconds(Motion.shake);
    if (!_effects || reduceMotion || t >= 1) return;
    final swing = math.sin(2 * math.pi * TankTokens.shakes * t) * (1 - t);
    canvas.translate(TankTokens.shakeReach * swing * _s, 0);
  }

  /// The light behind target [i], around [line] of it, which is [width] metres
  /// wide. It grows with the time that a piece has been in place, and has an
  /// outline as the pieces have, so that it is not only told by its colour.
  void _light(
    Canvas canvas,
    int i,
    Path line, {
    double width = 0,
    double reach = TankTokens.lightReach,
  }) {
    if (!_effects || _lights[i] == 0) return;
    final wide = (width + 2 * reach * _lights[i]) * _s;
    for (final (color, inset) in [
      (AppColors.pieceOutline, 0.0),
      (AppColors.targetGlow, 2 * _outline),
    ]) {
      if (wide <= inset) return;
      canvas.drawPath(
        line,
        _glow
          ..color = color
          ..strokeWidth = wide - inset,
      );
    }
  }

  void _drawRings(Canvas canvas) {
    final s = _s;
    for (final (i, p) in config.pegs.indexed) {
      _saveShaken(canvas, i);
      // Its round end stays behind the foot of the peg.
      final foot = _pt(p.x, p.base + TankTokens.lightReach);
      final top = _pt(p.x, p.top);
      _light(
        canvas,
        i,
        Path()
          ..moveTo(foot.dx, foot.dy)
          ..lineTo(top.dx, top.dy),
        width: 2 * pegR,
      );
      _badge(canvas, p.color, p.x, p.base);
      canvas.restore();
    }
    for (final p in sim.pieces) {
      _ring(canvas, p, front: false);
    }
    _line.strokeCap = StrokeCap.round;
    for (final (i, p) in config.pegs.indexed) {
      _saveShaken(canvas, i);
      if (art case final art?) {
        const half = pegFootHalf + pegFootR;
        final to = Rect.fromPoints(
          _pt(p.x - half, p.top + pegR),
          _pt(p.x + half, p.base - pegFootR),
        );
        canvas.drawImageRect(art, pegInArt, to, _targetPaint(p.color));
      } else {
        for (final (color, inset) in [
          (AppColors.pieceOutline, 0.0),
          (_targetColor(p.color), 2 * _outline),
        ]) {
          _line
            ..color = color
            ..strokeWidth = 2 * pegFootR * s - inset;
          canvas.drawLine(
            _pt(p.x - pegFootHalf, p.base),
            _pt(p.x + pegFootHalf, p.base),
            _line,
          );
          _line.strokeWidth = 2 * pegR * s - inset;
          canvas.drawLine(_pt(p.x, p.base), _pt(p.x, p.top), _line);
        }
      }
      _top(
        canvas,
        _pt(p.x, p.top + TankTokens.pegDecorLift),
        TankTokens.pegDecorTop,
        p.color,
      );
      canvas.restore();
    }
    for (final p in sim.pieces) {
      _ring(canvas, p, front: true);
    }
  }

  void _drawHoops(Canvas canvas) {
    final s = _s;
    for (final (i, h) in config.hoops.indexed) {
      _saveShaken(canvas, i);
      _light(canvas, i, Path()..addOval(_rim(h)), width: TankTokens.rimThick);
      _hoop(canvas, h, front: false);
      canvas.restore();
    }
    for (final p in sim.pieces) {
      final c = p.body.position;
      final o = _pt(c.x, c.y);
      _saveSized(canvas, p);
      canvas.drawCircle(o, ballR * s, _fill..color = AppColors.pieceOutline);
      if (art case final art?) {
        // It has a thin outline of its own.
        final box = Rect.fromCircle(
          center: o,
          radius: ballR * s - _outline / 2,
        );
        canvas.drawImageRect(art, ballInArt, box, _tints[p.color]);
      } else {
        canvas.drawCircle(
          o,
          ballR * s - _outline,
          _fill..color = AppColors.pieces[p.color],
        );
      }
      _decorateBall(canvas, p, o, ballR * s - _outline);
      // Upright however the ball turns: a turned one gets lost in the net.
      _symbol(canvas, p.color, o, TankTokens.ballSymbol * s);
      canvas.drawCircle(
        o - const Offset(TankTokens.ballGlossX, TankTokens.ballGlossY) * s,
        TankTokens.ballGloss * s,
        _fill..color = AppColors.ballGloss,
      );
      canvas.restore();
    }
    for (final (i, h) in config.hoops.indexed) {
      _saveShaken(canvas, i);
      _hoop(canvas, h, front: true);
      canvas.restore();
    }
  }

  /// The lines and their hooks, then the fish in front of them: first those
  /// that hang below the lid, so that one still in the water is never hidden.
  void _drawFishing(Canvas canvas) {
    final s = _s;
    final pieces = sim.pieces;
    Offset mouth(Piece fish) {
      final at = sim.mouthOf(fish);
      return _pt(at.x, at.y);
    }

    void line(Offset from, Offset to, {bool hook = false, int? color}) {
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..lineTo(to.dx, to.dy);
      if (hook) {
        // Round the bend and up again.
        const bend = TankTokens.hookBend;
        path.arcToPoint(
          to + const Offset(2 * bend, 0) * s,
          radius: Radius.circular(bend * s),
          clockwise: false,
        );
        path.relativeLineTo(0, -bend * s);
      }
      _line.strokeCap = StrokeCap.round;
      for (final (color, inset) in [
        (AppColors.pieceOutline, 0.0),
        (_targetColor(color), 2 * _outline),
      ]) {
        _line
          ..color = color
          ..strokeWidth = TankTokens.strandDp + 2 * _outline - inset;
        canvas.drawPath(path, _line);
      }
    }

    for (final (i, lure) in config.lures.indexed) {
      // The line hangs beside the lure: the bend of the hook is where a fish
      // takes it.
      final art = this.art;
      final x =
          lure.x - (art == null ? TankTokens.hookBend : TankTokens.hookRingX);
      final pulled = sim.pulledBy(i);
      if (pulled != null) {
        line(_pt(x, tankH), mouth(pulled), color: lure.color);
        continue;
      }
      _saveShaken(canvas, i);
      _badge(canvas, lure.color, lure.x, lure.y - TankTokens.hookBadgeDrop);
      final bend = _pt(lure.x, lure.y);
      _light(
        canvas,
        i,
        Path()
          ..moveTo(bend.dx, bend.dy)
          ..lineTo(bend.dx, bend.dy),
        reach: TankTokens.hookLightReach,
      );
      if (art == null) {
        line(_pt(x, tankH), _pt(x, lure.y), hook: true, color: lure.color);
      } else {
        line(
          _pt(x, tankH),
          _pt(x, lure.y + TankTokens.hookRingY),
          color: lure.color,
        );
        final corner = _pt(
          lure.x - TankTokens.hookBendX,
          lure.y + TankTokens.hookBendY,
        );
        const size = Size(TankTokens.hookWidth, TankTokens.hookHeight);
        canvas.drawImageRect(
          art,
          hookInArt,
          corner & size * s,
          _targetPaint(lure.color),
        );
      }
      _top(
        canvas,
        _pt(x, lure.y + TankTokens.floatLift),
        TankTokens.floatDecorTop,
        lure.color,
      );
      canvas.restore();
    }
    for (final landed in [true, false]) {
      for (final p in pieces.where((p) => p.landed == landed)) {
        if (landed) {
          final to = mouth(p);
          line(Offset(to.dx, _tank.top), to);
        }
        _fish(canvas, p);
      }
    }
  }

  /// The banks with the coins that went into them, then the coins still in
  /// the water, in front of the banks.
  void _drawCoins(Canvas canvas) {
    final s = _s;
    const wall = TankTokens.bankWall;
    for (final (i, bank) in config.banks.indexed) {
      final Bank(:x, :y, color: own) = bank;
      final eaves = y - roofRise, bottom = y - bankDepth;
      final ridge = _pt(x, y);
      final left = _pt(x - bankHalf, eaves);
      final right = _pt(x + bankHalf, eaves);
      final roof = Path()..addPolygon([ridge, right, left], true);
      final box = Rect.fromPoints(left, _pt(x + bankHalf, bottom));
      // The picture of a bank has round corners.
      final glass = art == null ? box : box.deflate(wall / 2 * s);
      _saveShaken(canvas, i);
      _badge(canvas, own, x, bottom);
      _light(canvas, i, Path()..addPolygon([left, ridge, right], false));
      canvas.drawRect(glass, _fill..color = AppColors.glassShine);

      // From the bottom up, as they lie on each other.
      final inside = [
        for (final p in sim.pieces)
          if (p.scored && p.bank == i) p,
      ]..sort((a, b) => a.body.position.y.compareTo(b.body.position.y));
      for (final coin in inside) {
        if (coin.landed) {
          _coin(canvas, coin);
          continue;
        }
        // On its way in it is seen above the ridge and inside the bank, not
        // beside the roof.
        canvas.save();
        canvas.clipPath(
          Path()
            ..addRect(box)
            ..addPath(roof, Offset.zero)
            ..addRect(Rect.fromLTRB(left.dx, _tank.top, right.dx, ridge.dy)),
        );
        _coin(canvas, coin);
        canvas.restore();
      }

      if (art case final art?) {
        canvas.drawImageRect(
          art,
          bankInArt,
          Rect.fromPoints(
            _pt(x - bankHalf, y),
            _pt(x + bankHalf, y - bankDepth),
          ),
          _targetPaint(own),
        );
        // Below the window, clear of the face and the coins.
        _top(
          canvas,
          _pt(x, y - TankTokens.bankDecorDrop),
          TankTokens.bankDecorTop,
          own,
        );
        canvas.restore();
        continue;
      }

      // Glass walls and a floor, inside the size that the physics has.
      final frame = Path()
        ..addPolygon([
          _pt(x - bankHalf + wall / 2, eaves),
          _pt(x - bankHalf + wall / 2, bottom + wall / 2),
          _pt(x + bankHalf - wall / 2, bottom + wall / 2),
          _pt(x + bankHalf - wall / 2, eaves),
        ], false);
      _line.strokeCap = StrokeCap.butt;
      for (final (color, inset) in [
        (AppColors.pieceOutline, 0.0),
        (_targetColor(own), 2 * _outline),
      ]) {
        _line
          ..color = color
          ..strokeWidth = wall * s - inset;
        canvas.drawPath(frame, _line);
      }
      // The outline of the roof is the inner half of a line along its edge.
      canvas.save();
      canvas.clipPath(roof);
      canvas.drawPath(roof, _fill..color = _targetColor(own));
      _line
        ..color = AppColors.pieceOutline
        ..strokeWidth = 2 * _outline;
      canvas.drawPath(roof, _line);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            ridge.dx - TankTokens.slotHalf * s,
            ridge.dy,
            ridge.dx + TankTokens.slotHalf * s,
            ridge.dy + TankTokens.slotDepth * s,
          ),
          Radius.circular(TankTokens.slotHalf * s),
        ),
        _fill..color = AppColors.pieceOutline,
      );
      canvas.restore();
      _top(
        canvas,
        _pt(x, y - TankTokens.roofDecorDrop),
        TankTokens.roofDecorTop,
        own,
      );
      canvas.restore();
    }
    for (final p in sim.pieces) {
      if (!p.scored) _coin(canvas, p);
    }
  }

  /// A coin turned towards the viewer, as a ring is: an oval around the bar
  /// that the physics has, with its edge below its face.
  void _coin(Canvas canvas, Piece piece) {
    final c = piece.body.position;
    final o = _pt(c.x, c.y);
    final color = AppColors.pieces[piece.color];
    const edge = TankTokens.coinEdge;
    _saveSized(canvas, piece);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(-piece.body.angle);
    canvas.scale(_s);
    const whole = Rect.fromLTRB(
      -coinTip,
      -TankTokens.coinFace,
      coinTip,
      TankTokens.coinFace,
    );
    canvas.drawOval(whole, _fill..color = AppColors.pieceOutline);
    final side = whole.deflate(_outline / _s);
    final face = Rect.fromLTRB(
      side.left,
      side.top,
      side.right,
      side.bottom - edge,
    );
    if (art case final art?) {
      canvas.drawImageRect(art, coinInArt, side, _tints[piece.color]);
    } else {
      canvas.drawOval(side, _fill..color = _side(color, front: false));
      canvas.drawOval(face, _fill..color = color);
    }
    _decorateCoin(canvas, color, face);
    canvas.restore();
    // Upright however the coin turns, as on a ball.
    final at = piece.body.worldPoint(Vector2(0, edge / 2));
    _symbol(canvas, piece.color, _pt(at.x, at.y), TankTokens.coinSymbol * _s);
    canvas.restore();
  }

  /// Darkens parts of the [face] of a coin, in its own metres.
  void _decorateCoin(Canvas canvas, Color color, Rect face) {
    if (decor == Decor.plain) return;
    const x = TankTokens.coinDecorX, half = TankTokens.coinDecorHalf;
    const rim = TankTokens.coinDecorRim;
    final dark = _decorColor(color);
    _fill.color = dark;
    switch (decor) {
      case Decor.plain:
        break;
      case Decor.dots:
        for (final at in [-x, x]) {
          canvas.drawCircle(Offset(at, face.center.dy), half, _fill);
        }
      case Decor.stars:
        // Along its edge.
        _line
          ..color = dark
          ..strokeWidth = rim;
        canvas.drawOval(face.deflate(rim / 2), _line);
      case Decor.candy:
        // Across the face, as far as it goes.
        canvas.save();
        canvas.clipPath(Path()..addOval(face));
        for (final at in [-x, x]) {
          canvas.drawRect(
            Rect.fromLTRB(at - half / 2, face.top, at + half / 2, face.bottom),
            _fill,
          );
        }
        canvas.restore();
      case Decor.waves:
        // Its near half.
        canvas.drawArc(face, 0, math.pi, false, _fill);
      case Decor.crown:
        _line
          ..color = dark
          ..strokeWidth = rim;
        canvas.drawOval(face.deflate(TankTokens.coinDecorInset), _line);
    }
  }

  static const _fishBox = Rect.fromLTRB(-fishMouth, -fishR, fishMouth, fishR);

  // A fish in metres, its mouth at +x: inside the bar that the physics has.
  static final _fishShape = Path.combine(
    PathOperation.union,
    Path()..addOval(
      const Rect.fromLTRB(TankTokens.fishBodyBack, -fishR, fishMouth, fishR),
    ),
    Path()..addPolygon(const [
      Offset(TankTokens.fishFinRoot, 0),
      Offset(TankTokens.fishFinEnd, -TankTokens.fishFinHalf),
      Offset(TankTokens.fishFinEnd, TankTokens.fishFinHalf),
    ], true),
  );

  void _fish(Canvas canvas, Piece piece) {
    final c = piece.body.position;
    final o = _pt(c.x, c.y);
    final color = AppColors.pieces[piece.color];
    _saveSized(canvas, piece);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(-piece.body.angle);
    canvas.scale(_s);
    if (art case final art?) {
      canvas.drawImageRect(art, fishInArt, _fishBox, _tints[piece.color]);
      _decorateFish(canvas, piece.color);
    } else {
      // The outline is the inner half of a line along the edge.
      canvas.clipPath(_fishShape);
      canvas.drawPath(_fishShape, _fill..color = color);
      _decorateFish(canvas, piece.color);
      _line
        ..strokeCap = StrokeCap.butt
        ..strokeWidth = 2 * _outline / _s
        ..color = AppColors.pieceOutline;
      canvas.drawPath(_fishShape, _line);
      canvas.drawCircle(
        const Offset(TankTokens.fishEyeX, -TankTokens.fishEyeY),
        TankTokens.fishEye,
        _fill..color = AppColors.pieceOutline,
      );
    }
    canvas.restore();
    // Upright however the fish turns, as on a ball.
    final at = piece.body.worldPoint(Vector2(TankTokens.fishSymbolX, 0));
    _symbol(canvas, piece.color, _pt(at.x, at.y), TankTokens.fishSymbol * _s);
    canvas.restore();
  }

  /// Darkens parts of a fish, in its own metres, clear of its symbol.
  void _decorateFish(Canvas canvas, int color) {
    if (decor == Decor.plain) return;
    _fill.color = _decorColor(AppColors.pieces[color]);

    // The fish from [left] to [right] and from [top] to [bottom].
    void part(
      double left,
      double right, [
      double top = -fishR,
      double bottom = fishR,
    ]) {
      final to = Rect.fromLTRB(left, top, right, bottom);
      final art = this.art;
      if (art == null) {
        canvas.drawRect(to, _fill);
        return;
      }
      final across = fishInArt.width / _fishBox.width;
      final down = fishInArt.height / _fishBox.height;
      final from = Rect.fromLTRB(
        fishInArt.left + (left - _fishBox.left) * across,
        fishInArt.top + (top - _fishBox.top) * down,
        fishInArt.left + (right - _fishBox.left) * across,
        fishInArt.top + (bottom - _fishBox.top) * down,
      );
      canvas.drawImageRect(art, from, to, _darkTints[color]);
    }

    const before = TankTokens.fishDecorBefore,
        behind = TankTokens.fishDecorBehind;
    const half = TankTokens.fishDecorHalf;
    switch (decor) {
      case Decor.plain:
        break;
      case Decor.dots:
        for (final x in [behind, before]) {
          canvas.drawCircle(Offset(x, 0), half, _fill);
        }
      case Decor.stars:
        // The tail fin.
        part(-fishMouth, TankTokens.fishBodyBack);
      case Decor.candy:
        for (final x in [behind, before]) {
          part(x - half / 2, x + half / 2);
        }
      case Decor.waves:
        // The belly.
        part(-fishMouth, fishMouth, TankTokens.fishDecorSide);
      case Decor.crown:
        // The back.
        part(-fishMouth, fishMouth, -fishR, -TankTokens.fishDecorSide);
    }
  }

  void _ring(Canvas canvas, Piece piece, {required bool front}) {
    final c = piece.body.position;
    final s = _s;
    _saveSized(canvas, piece);
    final o = _pt(c.x, c.y);
    canvas.translate(o.dx, o.dy);
    canvas.rotate(-piece.body.angle);
    // The physics ring is edge-on; draw it tilted toward the viewer so the
    // hole is visible. The far half goes behind the peg, the near half in front.
    final oval = Rect.fromCenter(
      center: Offset.zero,
      width: 2 * ringHalf * s,
      height: TankTokens.ringOval * s,
    );
    if (art case final art?) {
      // The far half goes a little on below the near one, or the water would
      // show between them.
      final top = front ? 0.5 : 0.0, bottom = front ? 1.0 : 0.52;
      Rect part(Rect whole) => Rect.fromLTRB(
        whole.left,
        whole.top + top * whole.height,
        whole.right,
        whole.top + bottom * whole.height,
      );
      canvas.drawImageRect(
        art,
        part(ringInArt),
        part(oval.inflate(ringTube * s)),
        (front ? _tints : _farTints)[piece.color],
      );
    } else {
      _halfOval(
        canvas,
        oval,
        2 * ringTube * s,
        AppColors.pieces[piece.color],
        front: front,
      );
    }
    _decorateRing(canvas, oval, front: front);
    if (front) {
      final size = (ringTube * s - _outline) * TankTokens.ringSymbolSize;
      const n = TankTokens.ringSymbols;
      for (var i = 0; i < n; i++) {
        final t = math.pi / 2 + (i - (n - 1) / 2) * TankTokens.ringSymbolAngle;
        final across = oval.width / 2, down = oval.height / 2;
        canvas.save();
        canvas.translate(across * math.cos(t), down * math.sin(t));
        // Along the ring.
        canvas.rotate(math.atan2(-down * math.cos(t), across * math.sin(t)));
        _symbol(canvas, piece.color, Offset.zero, size);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  /// Darkens parts of a half ring. Only bands: a shape in the narrow gap between
  /// two symbols would read as one more symbol.
  void _decorateRing(Canvas canvas, Rect oval, {required bool front}) {
    if (decor == Decor.plain) return;
    final band = 2 * (ringTube * _s - _outline);
    final start = front ? 0.0 : math.pi;
    const middle = math.pi / 2, step = TankTokens.ringSymbolAngle;
    _line
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = band
      ..color = AppColors.shade.withValues(alpha: DecorTokens.pieceDark);
    void part(double from, double to) =>
        canvas.drawArc(oval, start + from, to - from, false, _line);
    // Along an edge, over the share [edge] of the band.
    void rail(double edge, {required bool outer}) {
      final off = (1 - edge) / 2 * band;
      _line.strokeWidth = edge * band;
      canvas.drawArc(
        oval.inflate(outer ? off : -off),
        start,
        math.pi,
        false,
        _line,
      );
    }

    switch (decor) {
      case Decor.plain:
        break;
      case Decor.dots:
        for (final gap in [-1.5, -0.5, 0.5, 1.5]) {
          final at = middle + gap * step;
          part(at - TankTokens.ringDecorGap, at + TankTokens.ringDecorGap);
        }
      case Decor.stars:
        rail(TankTokens.ringDecorEdge, outer: true);
      case Decor.candy:
        part(0, middle - 1.5 * step);
        part(middle + 1.5 * step, math.pi);
      case Decor.waves:
        rail(TankTokens.ringDecorEdge, outer: false);
      case Decor.crown:
        for (final outer in [true, false]) {
          rail(TankTokens.ringDecorRail, outer: outer);
        }
    }
  }

  // On a ball with the radius 1.
  static final _ballFace = Path()
    ..addOval(Rect.fromCircle(center: Offset.zero, radius: 1));
  static const _ballBelt = Rect.fromLTRB(
    -1,
    -TankTokens.ballDecorBelt,
    1,
    TankTokens.ballDecorBelt,
  );
  static final _ballSea = Path()
    ..moveTo(-1, 0)
    ..relativeQuadraticBezierTo(0.5, -TankTokens.ballDecorWave, 1, 0)
    ..relativeQuadraticBezierTo(0.5, TankTokens.ballDecorWave, 1, 0)
    ..lineTo(1, 1)
    ..lineTo(-1, 1)
    ..close();

  /// Darkens parts of a ball with the radius [r], which turn with it.
  void _decorateBall(Canvas canvas, Piece piece, Offset c, double r) {
    if (decor == Decor.plain) return;
    // See-through, so that the shadow of a picture stays.
    final color = AppColors.shade.withValues(alpha: DecorTokens.pieceDark);
    final box = Rect.fromCircle(center: c, radius: r);
    final turn = -piece.body.angle;
    _fill.color = color;
    // Draws on the ball as if its radius were 1.
    void onFace(VoidCallback draw) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(turn);
      canvas.scale(r);
      canvas.clipPath(_ballFace);
      draw();
      canvas.restore();
    }

    switch (decor) {
      case Decor.plain:
        break;
      case Decor.dots:
        const rim = TankTokens.ballDecorRim;
        _line
          ..strokeWidth = rim * r
          ..color = color;
        canvas.drawCircle(c, (1 - rim / 2) * r, _line);
      case Decor.stars:
        const half = TankTokens.ballDecorCap;
        for (final pole in [math.pi / 2, -math.pi / 2]) {
          canvas.drawArc(box, turn + pole - half, 2 * half, false, _fill);
        }
      case Decor.candy:
        for (var i = 0; i < 3; i++) {
          final from = turn + i * 2 * math.pi / 3;
          canvas.drawArc(box, from, math.pi / 3, true, _fill);
        }
      case Decor.waves:
        onFace(() => canvas.drawPath(_ballSea, _fill));
      case Decor.crown:
        onFace(() => canvas.drawRect(_ballBelt, _fill));
    }
  }

  static Color _decorColor(Color piece) =>
      Color.lerp(piece, AppColors.shade, DecorTokens.pieceDark)!;

  /// The shape of the decor on a target for the piece colour [color], [r]
  /// metres to each side of [c].
  void _top(Canvas canvas, Offset c, double r, int? color) {
    final shape = decor.top;
    if (shape == null) return;
    final scale = r * _s;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    _line
      ..strokeWidth = 2 * _outline / scale
      ..color = AppColors.pieceOutline;
    canvas.drawPath(shape, _line);
    canvas.drawPath(shape, _fill..color = _targetColor(color));
    canvas.restore();
  }

  /// White, or the piece colour that a target is for.
  Color _targetColor(int? color) =>
      color == null ? AppColors.target : AppColors.pieces[color];

  /// The same for the picture of a target.
  Paint _targetPaint(int? color) => color == null ? _picture : _tints[color];

  /// The badge of a target for one colour, hung under ([x], [y]): the colour and
  /// its symbol as a ball has them, in a white rim. Pieces pass in front of it.
  void _badge(Canvas canvas, int? color, double x, double y) {
    if (color == null) return;
    final c = _pt(x, y - TankTokens.badgeDrop);
    final r = ballR * _s;
    canvas.drawCircle(c, r, _fill..color = AppColors.pieceOutline);
    canvas.drawCircle(c, r - _outline, _fill..color = AppColors.target);
    canvas.drawCircle(
      c,
      r - _outline - TankTokens.badgeRim * _s,
      _fill..color = AppColors.pieces[color],
    );
    _symbol(canvas, color, c, TankTokens.ballSymbol * _s);
  }

  /// The symbol of the piece colour [color] around [c], [r] to each side.
  void _symbol(Canvas canvas, int color, Offset c, double r) {
    _fill.color = AppColors.pieceSymbol;
    void bar(double width, double height, [double y = 0]) => canvas.drawRect(
      Rect.fromCenter(
        center: c + Offset(0, y * r),
        width: width * r,
        height: height * r,
      ),
      _fill,
    );
    void shape(List<Offset> points) => canvas.drawPath(
      Path()..addPolygon([for (final p in points) c + p * r], true),
      _fill,
    );
    switch (color) {
      case 0:
        canvas.drawCircle(c, 0.72 * r, _fill);
      case 1:
        bar(2, 0.45, -0.45);
        bar(2, 0.45, 0.45);
      case 2:
        shape(const [Offset(0, -1), Offset(1, 0.8), Offset(-1, 0.8)]);
      case 3:
        bar(2, 0.6);
        bar(0.6, 2);
      case 4:
        bar(1.5, 1.5);
      case 5:
        shape([
          for (var i = 0; i < 10; i++)
            Offset.fromDirection((i / 5 - 0.5) * math.pi, i.isEven ? 1 : 0.45),
        ]);
    }
  }

  void _halfOval(
    Canvas canvas,
    Rect oval,
    double width,
    Color color, {
    required bool front,
  }) {
    final start = front ? 0.0 : math.pi;
    _line
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = width
      ..color = AppColors.pieceOutline;
    canvas.drawArc(oval, start, math.pi, false, _line);
    _line
      ..strokeWidth = width - 2 * _outline
      ..color = _side(color, front: front);
    canvas.drawArc(oval, start, math.pi, false, _line);
  }

  /// The far half of a ring or a rim is darker than the near one.
  static Color _side(Color color, {required bool front}) =>
      front ? color : Color.lerp(color, AppColors.shade, 0.22)!;

  Rect _rim(Hoop h) => Rect.fromCenter(
    center: _pt(h.x, h.y),
    width: 2 * config.rimHalf * _s,
    height: 0.3 * _s,
  );

  void _hoop(Canvas canvas, Hoop h, {required bool front}) {
    final s = _s, rim = config.rimHalf;
    final oval = _rim(h);
    if (!front) _badge(canvas, h.color, h.x, h.y - netDepth);
    if (art case final art?) {
      _hoopPicture(canvas, art, h, front: front);
      return;
    }
    if (!front) {
      _halfOval(
        canvas,
        oval,
        TankTokens.rimThick * s,
        _targetColor(h.color),
        front: false,
      );
      return;
    }
    // Net: strands from rim to a narrower bottom, with two cross bands. Only
    // its silhouette is outlined, or the strands would hide the balls inside.
    _line
      ..strokeCap = StrokeCap.butt
      ..strokeWidth = TankTokens.strandDp
      ..color = AppColors.target;
    final bottom = h.y - netDepth;
    for (var i = 1; i < 6; i++) {
      final t = i / 6 * 2 - 1;
      canvas.drawLine(
        _pt(h.x + t * rim, h.y - 0.15), // hidden by the rim
        _pt(h.x + t * netBottomHalf, bottom),
        _line,
      );
    }
    for (final t in [0.35, 0.7]) {
      final half = rim + (netBottomHalf - rim) * t;
      canvas.drawLine(
        _pt(h.x - half, h.y - netDepth * t),
        _pt(h.x + half, h.y - netDepth * t),
        _line,
      );
    }
    final silhouette = Path()
      ..addPolygon([
        _pt(h.x - rim, h.y - 0.02),
        _pt(h.x - netBottomHalf, bottom),
        _pt(h.x + netBottomHalf, bottom),
        _pt(h.x + rim, h.y - 0.02),
      ], false);
    _line
      ..strokeWidth = TankTokens.strandDp + 2 * _outline
      ..color = AppColors.pieceOutline;
    canvas.drawPath(silhouette, _line);
    _line
      ..strokeWidth = TankTokens.strandDp
      ..color = AppColors.target;
    canvas.drawPath(silhouette, _line);
    _halfOval(
      canvas,
      oval,
      TankTokens.rimThick * s,
      _targetColor(h.color),
      front: true,
    );
    _decorateRim(canvas, h);
  }

  void _decorateRim(Canvas canvas, Hoop h) {
    for (final x in [h.x - config.rimHalf, h.x + config.rimHalf]) {
      _top(canvas, _pt(x, h.y), TankTokens.rimDecorTop, h.color);
    }
  }

  /// The far half of the rim and the base of the net go behind the balls, the
  /// near half and the net in front of them.
  void _hoopPicture(Canvas canvas, Image art, Hoop h, {required bool front}) {
    final s = _s, c = _pt(h.x, h.y);
    if (front) {
      canvas.drawImageRect(
        art,
        config.narrow ? narrowNetInArt : netInArt,
        c.translate(-TankTokens.netWidth / 2 * s, 0) &
            const Size(TankTokens.netWidth, TankTokens.netHeight) * s,
        _picture,
      );
    } else {
      canvas.drawImageRect(
        art,
        netBaseInArt,
        Rect.fromCenter(
          center: c.translate(0, TankTokens.netBaseDrop * s),
          width: TankTokens.netBaseWidth * s,
          height: TankTokens.netBaseHeight * s,
        ),
        _picture,
      );
    }
    final half = Size(rimInArt.width, rimInArt.height / 2);
    final width = (2 * config.rimHalf + TankTokens.rimThick) * s;
    final height = TankTokens.rimHeight / 2 * s;
    canvas.drawImageRect(
      art,
      (front ? rimInArt.centerLeft : rimInArt.topLeft) & half,
      c.translate(-width / 2, front ? 0 : -height) & Size(width, height),
      _targetPaint(h.color),
    );
    if (front) _decorateRim(canvas, h);
  }

  /// A rubber dome on a plastic base.
  void _buttons(Canvas canvas) {
    final r = pumpRadius;
    final outline = math.max(
      TankTokens.outlineMinDp,
      r * PumpButtonTokens.outline,
    );
    void disc(Offset center, double radius, Color color) {
      canvas.drawCircle(center, radius, _fill..color = AppColors.pieceOutline);
      canvas.drawCircle(center, radius - outline, _fill..color = color);
    }

    for (var i = 0; i < 2; i++) {
      final pump = sim.pumps[i];
      final c = pumpCenter(i);
      // The dome sinks when held and stays flat until the air is back.
      final up = pump.held ? 0.0 : pump.air;
      final dome =
          c +
          Offset(
            0,
            r * lerpDouble(PumpButtonTokens.sunk, PumpButtonTokens.raised, up)!,
          );
      final domeRadius = r * PumpButtonTokens.dome;
      final base = c + Offset(0, r * PumpButtonTokens.baseDrop);

      disc(base, r * PumpButtonTokens.base, skin.buttonRim);
      canvas.save();
      canvas.clipPath(
        Path()..addOval(
          Rect.fromCircle(
            center: base,
            radius: r * PumpButtonTokens.base - outline,
          ),
        ),
      );
      canvas.drawCircle(
        dome + Offset(0, r * PumpButtonTokens.shadowDrop * up),
        domeRadius,
        _fill
          ..color = AppColors.pieceOutline.withValues(
            alpha: PumpButtonTokens.shadow,
          ),
      );
      canvas.restore();
      disc(dome, domeRadius, skin.button);

      final face = domeRadius - outline;
      decor.paintButton(canvas, dome, face, skin);
      canvas.save();
      canvas.translate(dome.dx, dome.dy);
      canvas.scale(face);
      canvas.drawCircle(Offset.zero, 1, _domeShade);
      canvas.rotate(PumpButtonTokens.glossAngle);
      canvas.drawOval(
        PumpButtonTokens.gloss,
        _domeGloss
          ..color = AppColors.gloss.withValues(
            alpha: lerpDouble(
              PumpButtonTokens.glossSunk,
              PumpButtonTokens.glossRaised,
              up,
            ),
          ),
      );
      canvas.restore();
    }
  }

  @override
  void onRemove() {
    _case?.dispose();
    _mould?.dispose();
    sim.dispose();
    super.onRemove();
  }
}
