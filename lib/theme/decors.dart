import 'dart:math' as math;
import 'dart:ui';

import 'skin_prints.dart';
import 'skins.dart';
import 'tokens.dart';

/// What is printed on the case and the pumps of a toy, and the shape on top of
/// its targets. [plain] leaves the case to the print of its skin. The names are storage keys, so renaming one loses saved data.
enum Decor {
  plain,
  dots,
  stars,
  candy,
  waves,
  crown;

  /// Prints on a case of [skin] that fills [size]. The print is lighter than the
  /// plastic, so that ink and rims stay as readable as without it. It fades out
  /// over [fade] at the top and at the bottom. Shapes that lie under [cover] are
  /// left out.
  void paintCase(
    Canvas canvas,
    Size size,
    Skin skin, {
    double scale = 1,
    double fade = 0,
    Rect cover = Rect.zero,
  }) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(
      _casePrint(
        skin,
        size / scale,
        Rect.fromPoints(cover.topLeft / scale, cover.bottomRight / scale),
      ),
      Paint()
        ..color = Color.lerp(
          skin.caseColor,
          AppColors.gloss,
          DecorTokens.caseLight,
        )!,
    );
    canvas.restore();
    for (final (from, to) in [
      if (fade > 0) ...[(0.0, fade), (size.height, size.height - fade)],
    ]) {
      canvas.drawRect(
        Rect.fromPoints(Offset(0, from), Offset(size.width, to)),
        Paint()
          ..shader = Gradient.linear(Offset(0, from), Offset(0, to), [
            skin.caseColor,
            skin.caseColor.withValues(alpha: 0),
          ]),
      );
    }
    canvas.restore();
  }

  Path _casePrint(Skin skin, Size size, Rect cover) {
    final path = Path();
    // Rows of [step], every other one shifted by half of it. A shape is left out
    // when it is [inside] the cover or deeper in it.
    void rows(
      double step,
      Offset first,
      double inside,
      void Function(Offset at, int row, int column) add,
    ) {
      final hidden = cover.deflate(inside);
      for (var row = 0; first.dy + (row - 1) * step / 2 < size.height; row++) {
        final shift = row.isEven ? 0.0 : step / 2;
        for (
          var column = 0;
          first.dx + shift + (column - 1) * step < size.width;
          column++
        ) {
          final at = first + Offset(shift + column * step, row * step / 2);
          if (!hidden.contains(at)) add(at, row, column);
        }
      }
    }

    switch (this) {
      case plain:
        const r = DecorTokens.motif, step = DecorTokens.motifStep;
        // The shapes have holes.
        path.fillType = PathFillType.evenOdd;
        // The same on the left as on the right.
        final first = Offset(
          size.width / 2 % step - step,
          DecorTokens.motifTop,
        );
        final (large, small) = skinPrints[skin]!;
        rows(step, first, -r, (at, row, column) {
          final turn = column.isEven
              ? -DecorTokens.motifTurn
              : DecorTokens.motifTurn;
          path.addPath(
            row.isEven
                ? placed(large, at, scale: r, turn: turn)
                : placed(
                    small,
                    at,
                    scale: r * DecorTokens.motifSmall,
                    turn: -turn,
                  ),
            Offset.zero,
          );
        });
      case dots:
        const r = DecorTokens.dot;
        rows(DecorTokens.dotStep, DecorTokens.firstDot, r, (at, _, _) {
          path.addOval(Rect.fromCircle(center: at, radius: r));
        });
      case stars:
        const r = DecorTokens.star;
        rows(DecorTokens.starStep, DecorTokens.firstStar, r, (at, row, column) {
          (row ~/ 2 + column).isEven
              ? _addStar(path, at, r)
              : _addStar(path, at, r * 0.75, points: 4, inner: 0.3);
        });
      case candy:
        const width = DecorTokens.stripe;
        final h = size.height;
        for (var x = -h; x < size.width; x += 2 * width) {
          path.addPolygon([
            Offset(x, h),
            Offset(x + h, 0),
            Offset(x + h + width, 0),
            Offset(x + width, h),
          ], true);
        }
      case waves:
        const half = DecorTokens.waveLength / 2, high = DecorTokens.waveHigh;
        final crests = (size.width / half).ceil();
        for (
          var y = DecorTokens.waveStep / 2;
          y < size.height + DecorTokens.waveStep;
          y += DecorTokens.waveStep
        ) {
          path.moveTo(0, y);
          for (var i = 0; i < crests; i++) {
            final up = i.isEven ? -high : high;
            path.relativeQuadraticBezierTo(half / 2, up, half, 0);
          }
          path.relativeLineTo(0, DecorTokens.waveThick);
          for (var i = crests - 1; i >= 0; i--) {
            final up = i.isEven ? -high : high;
            path.relativeQuadraticBezierTo(-half / 2, up, -half, 0);
          }
          path.close();
        }
      case crown:
        const r = DecorTokens.crown;
        rows(DecorTokens.crownStep, DecorTokens.firstCrown, r, (at, row, _) {
          path.addPath(
            row.isEven
                ? placed(_crown, at, scale: r)
                : placed(_gem, at, scale: r * DecorTokens.crownGem),
            Offset.zero,
          );
        });
    }
    return path;
  }

  /// Prints on the round face of a pump of [skin], lighter than the face.
  void paintButton(Canvas canvas, Offset center, double radius, Skin skin) {
    final print = _buttonPrints[this];
    if (print == null) return;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(radius);
    canvas.drawPath(
      print,
      Paint()
        ..color = Color.lerp(
          skin.button,
          AppColors.gloss,
          DecorTokens.buttonLight,
        )!,
    );
    canvas.restore();
  }

  /// The shape on top of a target, about 1 to each side of its middle; null for
  /// none. It must not look like one of the six symbols, or it would seem to
  /// ask for that piece.
  Path? get top => _tops[this];
}

void _addStar(
  Path path,
  Offset center,
  double radius, {
  int points = 5,
  double inner = 0.5,
}) => path.addPolygon([
  for (var i = 0; i < 2 * points; i++)
    center +
        Offset.fromDirection(
          (i / points - 0.5) * math.pi,
          i.isEven ? radius : radius * inner,
        ),
], true);

Rect _circle(Offset center, double radius) =>
    Rect.fromCircle(center: center, radius: radius);

/// About 1 to each side of its middle, as the other shapes here.
final _crown = Path()
  ..addPolygon(const [
    Offset(-1, -0.55),
    Offset(-0.5, 0.05),
    Offset(0, -0.9),
    Offset(0.5, 0.05),
    Offset(1, -0.55),
    Offset(0.78, 0.8),
    Offset(-0.78, 0.8),
  ], true);

final _gem = Path()
  ..addPolygon(const [
    Offset(0, -1),
    Offset(0.7, 0),
    Offset(0, 1),
    Offset(-0.7, 0),
  ], true);

/// On a face with the radius 1.
final _buttonPrints = {
  Decor.dots: Path()
    ..addOval(_circle(Offset.zero, 0.16))
    ..addPath(
      [for (var i = 0; i < 8; i++) Offset.fromDirection(i * math.pi / 4, 0.6)]
          .fold(Path(), (path, at) => path..addOval(_circle(at, 0.12))),
      Offset.zero,
    ),
  Decor.stars: () {
    final path = Path();
    _addStar(path, Offset.zero, 0.62);
    return path;
  }(),
  Decor.candy: () {
    const blades = 7, bend = 0.5, half = math.pi / blades;
    final path = Path();
    for (var i = 0; i < blades; i++) {
      final from = 2 * i * half;
      final near = Offset.fromDirection(from - bend, 0.6);
      final far = Offset.fromDirection(from + half - bend, 0.6);
      final start = Offset.fromDirection(from);
      path
        ..moveTo(0, 0)
        ..quadraticBezierTo(near.dx, near.dy, start.dx, start.dy)
        ..arcToPoint(
          Offset.fromDirection(from + half),
          radius: const Radius.circular(1),
        )
        ..quadraticBezierTo(far.dx, far.dy, 0, 0);
    }
    return path;
  }(),
  // Rings on the water.
  Decor.waves: Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(_circle(Offset.zero, 0.74))
    ..addOval(_circle(Offset.zero, 0.58))
    ..addOval(_circle(Offset.zero, 0.4))
    ..addOval(_circle(Offset.zero, 0.24)),
  Decor.crown: placed(_crown, const Offset(0, 0.03), scale: 0.6),
};

final _tops = {
  // A flower.
  Decor.dots: () {
    final path = Path()..addOval(_circle(Offset.zero, 0.3));
    for (var i = 0; i < 5; i++) {
      final at = Offset.fromDirection((i / 2.5 - 0.5) * math.pi, 0.58);
      path.addOval(_circle(at, 0.5));
    }
    return path;
  }(),
  // A crescent moon. It sits high: the end of the peg would show in its gap.
  Decor.stars: Path.combine(
    PathOperation.difference,
    Path()..addOval(_circle(const Offset(0, -0.55), 1.1)),
    Path()..addOval(_circle(const Offset(0.6, -0.88), 0.78)),
  ),
  // A heart.
  Decor.candy: Path()
    ..moveTo(0, 1)
    ..cubicTo(-1.9, -0.2, -0.8, -1.4, 0, -0.45)
    ..cubicTo(0.8, -1.4, 1.9, -0.2, 0, 1),
  // The tail of a whale.
  Decor.waves: Path()
    ..moveTo(-0.2, 1)
    ..quadraticBezierTo(-0.12, 0.4, -0.3, 0.2)
    ..cubicTo(-0.9, 0.3, -1.3, -0.2, -1.25, -0.85)
    ..quadraticBezierTo(-0.35, -0.9, 0, -0.25)
    ..quadraticBezierTo(0.35, -0.9, 1.25, -0.85)
    ..cubicTo(1.3, -0.2, 0.9, 0.3, 0.3, 0.2)
    ..quadraticBezierTo(0.12, 0.4, 0.2, 1)
    ..close(),
  Decor.crown: _crown,
};
