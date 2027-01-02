import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'skins.dart';

/// The two shapes of the print that belongs to each skin, a large and a small
/// one, about 1 to each side of their middle.
final Map<Skin, (Path, Path)> skinPrints = {
  Skin.sunny: (_sun(), _cloud()),
  Skin.bubblegum: (_candy(), _bubble()),
  Skin.mint: (_sprig(), _leaf()),
  Skin.sky: (_balloon(), _kite()),
  Skin.grape: (_grapes(), _grape()),
  Skin.lime: (_slice(), _halfSlice()),
  Skin.tangerine: (_tangerine(), _blossom()),
};

/// [path] turned, then scaled, then moved to [at].
Path placed(Path path, Offset at, {double scale = 1, double turn = 0}) {
  final c = math.cos(turn) * scale, s = math.sin(turn) * scale;
  return path.transform(
    Float64List.fromList([
      ...[c, s, 0, 0],
      ...[-s, c, 0, 0],
      ...[0, 0, 1, 0],
      ...[at.dx, at.dy, 0, 1],
    ]),
  );
}

Path _disc(double x, double y, double radius) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: radius));

Path _bar(double width, double from, double to) => Path()
  ..addRRect(
    RRect.fromLTRBR(
      -width / 2,
      from,
      width / 2,
      to,
      Radius.circular(width / 2),
    ),
  );

Path _join(Iterable<Path> paths) =>
    paths.reduce((a, b) => Path.combine(PathOperation.union, a, b));

Path _cut(Path path, Iterable<Path> holes) =>
    Path.combine(PathOperation.difference, path, _join(holes));

/// [path] at [count] angles around the middle.
Iterable<Path> _around(int count, Path path) => [
  for (var i = 0; i < count; i++)
    placed(path, Offset.zero, turn: 2 * math.pi * i / count),
];

Path _sun() => _join([_disc(0, 0, 0.52), ..._around(8, _bar(0.2, -1, -0.68))]);

Path _cloud() => _join([
  _disc(-0.52, 0.1, 0.4),
  _disc(0.02, -0.16, 0.54),
  _disc(0.58, 0.12, 0.38),
  Path()..addRRect(
    RRect.fromLTRBR(-0.9, 0, 0.94, 0.5, const Radius.circular(0.25)),
  ),
]);

/// A sweet in its wrapper.
Path _candy() {
  final wing = Path()
    ..moveTo(0.52, 0)
    ..lineTo(1.05, -0.46)
    ..quadraticBezierTo(0.9, 0, 1.05, 0.46)
    ..close();
  final band = Path()
    ..moveTo(-0.3, -0.7)
    ..quadraticBezierTo(0.1, 0, -0.3, 0.7)
    ..lineTo(-0.1, 0.7)
    ..quadraticBezierTo(0.3, 0, -0.1, -0.7)
    ..close();
  return _join([
    _cut(_disc(0, 0, 0.54), [band]),
    wing,
    placed(wing, Offset.zero, turn: math.pi),
  ]);
}

Path _bubble() => _join([
  _cut(_disc(0, 0, 0.8), [_disc(0, 0, 0.6)]),
  _disc(-0.24, -0.24, 0.17),
]);

/// Points up; its foot is at 1.
Path _leaf() {
  final blade = Path()
    ..moveTo(0, -1)
    ..cubicTo(0.75, -0.55, 0.75, 0.35, 0, 0.8)
    ..cubicTo(-0.75, 0.35, -0.75, -0.55, 0, -1);
  return _join([
    _cut(blade, [_bar(0.12, -0.55, 1)]),
    _bar(0.12, 0.62, 1),
  ]);
}

Path _sprig() {
  final leaf = placed(_leaf(), const Offset(0, -0.35), scale: 0.65);
  return _join([
    leaf,
    for (final side in [-1.0, 1.0])
      placed(_leaf(), Offset(side * 0.52, 0.3), scale: 0.55, turn: side * 1.05),
    _bar(0.1, 0.25, 1),
  ]);
}

/// A hot-air balloon.
Path _balloon() {
  final envelope = Path()
    ..moveTo(-0.24, 0.5)
    ..cubicTo(-0.5, 0.2, -0.72, 0.02, -0.72, -0.28)
    ..arcToPoint(const Offset(0.72, -0.28), radius: const Radius.circular(0.72))
    ..cubicTo(0.72, 0.02, 0.5, 0.2, 0.24, 0.5)
    ..close();
  Path seam(double side) => Path()
    ..moveTo(side * 0.28, -0.85)
    ..quadraticBezierTo(side * 0.5, -0.2, side * 0.12, 0.42)
    ..lineTo(side * 0.02, 0.42)
    ..quadraticBezierTo(side * 0.34, -0.2, side * 0.16, -0.9)
    ..close();
  return _join([
    _cut(envelope, [seam(-1), seam(1)]),
    Path()..addRRect(
      RRect.fromLTRBR(-0.2, 0.64, 0.2, 1, const Radius.circular(0.08)),
    ),
  ]);
}

/// Its tail hangs down to the left.
Path _kite() => _join([
  _cut(
    Path()..addPolygon(const [
      Offset(0.2, -1),
      Offset(0.82, -0.3),
      Offset(0.2, 0.55),
      Offset(-0.42, -0.3),
    ], true),
    [
      placed(_bar(0.1, -0.9, 0.5), const Offset(0.2, 0)),
      Path()..addRect(const Rect.fromLTRB(-0.5, -0.35, 0.9, -0.25)),
    ],
  ),
  _disc(0.06, 0.72, 0.1),
  _disc(-0.18, 0.84, 0.1),
  _disc(-0.44, 0.8, 0.1),
]);

Path _grapes() => _join([
  for (final (x, y) in [
    (-0.52, -0.3),
    (0.0, -0.3),
    (0.52, -0.3),
    (-0.26, 0.17),
    (0.26, 0.17),
    (0.0, 0.64),
  ])
    _disc(x, y, 0.235),
  placed(_leaf(), const Offset(0.28, -0.76), scale: 0.36, turn: 1.2),
  _bar(0.1, -0.98, -0.5),
]);

Path _grape() => _cut(_disc(0, 0, 0.62), [_disc(-0.2, -0.2, 0.15)]);

Path _wedge(double half) => Path()
  ..moveTo(0, -0.14)
  ..lineTo(-0.66 * math.sin(half), -0.66 * math.cos(half))
  ..arcToPoint(
    Offset(0.66 * math.sin(half), -0.66 * math.cos(half)),
    radius: const Radius.circular(0.66),
  )
  ..close();

Path _slice() => _join([
  _cut(_disc(0, 0, 0.95), [_disc(0, 0, 0.8)]),
  ..._around(8, _wedge(0.29)),
]);

Path _halfSlice() => placed(
  Path.combine(
    PathOperation.intersect,
    _slice(),
    Path()..addRect(const Rect.fromLTRB(-1, -1, 1, 0)),
  ),
  const Offset(0, 0.45),
);

Path _tangerine() => _join([
  _cut(_disc(0, 0.16, 0.74), [
    placed(_bar(0.13, -0.3, 0.3), const Offset(-0.42, 0.06), turn: 0.35),
  ]),
  placed(_leaf(), const Offset(0.34, -0.74), scale: 0.4, turn: 1.15),
  _bar(0.12, -0.92, -0.5),
]);

Path _blossom() =>
    _cut(_join(_around(5, _disc(0, -0.5, 0.36))), [_disc(0, 0, 0.2)]);
