import 'dart:math' as math;
import 'dart:ui';

import 'skins.dart';
import 'tokens.dart';

/// What is printed on the case and the pumps of a toy, and the shape on top of
/// its targets. The names are storage keys, so renaming one loses saved data.
enum Decor {
  plain,
  dots,
  stars,
  candy;

  /// Prints on a case of [skin] that fills [size]. The print is lighter than the
  /// plastic, so that ink and rims stay as readable as without it. It fades out
  /// at the top and the bottom over the given lengths, and leaves out what lies
  /// under [cover].
  void paintCase(
    Canvas canvas,
    Size size,
    Skin skin, {
    double scale = 1,
    double fadeTop = 0,
    double fadeBottom = 0,
    Rect cover = Rect.zero,
  }) {
    if (this == plain) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(
      _casePrint(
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
      (0.0, fadeTop),
      (size.height, size.height - fadeBottom),
    ]) {
      if (from == to) continue;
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

  Path _casePrint(Size size, Rect cover) {
    final path = Path();
    // Rows of [step], every other one shifted by half of it.
    void rows(
      double step,
      Offset first,
      double radius,
      void Function(Offset at, int row, int column) add,
    ) {
      final hidden = cover.deflate(radius);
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
        break;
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
};
