import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show Rot, initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:pocketwatertoys/theme/tokens.dart';

const _zoom = 3;

/// What [game] draws in a square of [side] metres around a point of its tank:
/// the pixels that have a given colour.
Future<Set<(int, int)> Function(Color)> look(
  TankGame game,
  double x,
  double y,
  double side,
) async {
  final area = Rect.fromCenter(
    center: game.toCanvas(x, y),
    width: side * game.metre,
    height: side * game.metre,
  );
  final width = (area.width * _zoom).ceil();
  final recorder = PictureRecorder();
  game.render(
    Canvas(recorder)
      ..scale(_zoom.toDouble())
      ..translate(-area.left, -area.top),
  );
  final image = await recorder.endRecording().toImage(width, width);
  final pixels = (await image.toByteData())!;
  return (color) {
    final rgba = (color.toARGB32() << 8 | 0xFF) & 0xFFFFFFFF;
    return {
      for (var y = 0; y < width; y++)
        for (var x = 0; x < width; x++)
          if (pixels.getUint32((y * width + x) * 4) == rgba) (x, y),
    };
  };
}

void main() {
  setUpAll(initializeForge2D);

  /// The white pixels of the piece with [color], turned by [angle] and alone in
  /// open water. Nothing else there is white, so this is what is left to tell
  /// it by once the colours are gone.
  Future<Set<(int, int)>> symbol(
    Toy toy,
    int color, {
    double angle = 0,
    double side = 1.2,
  }) async {
    final colors = [for (var i = 0; i < AppColors.pieces.length; i++) i];
    final game = TankGame(
      toy == Toy.rings
          ? TankConfig.rings(pegs: freeRings.pegs, pieceColors: colors)
          : TankConfig.hoops(hoops: freeHoops.hoops, pieceColors: colors),
      skin: Skin.sunny,
    )..onGameResize(Vector2(360, 592));
    addTearDown(() => game.sim.dispose());
    for (final p in game.sim.pieces) {
      p.body.setTransform(Vector2(3, 8.5), const Rot.identity());
    }
    game.sim.pieces
        .firstWhere((p) => p.color == color)
        .body
        .setTransform(Vector2(3, 1.6), Rot.fromAngle(angle));
    return (await look(game, 3, 1.6, side))(AppColors.pieceSymbol);
  }

  for (final toy in Toy.values) {
    test('$toy: pieces can be told apart without their colours', () async {
      final symbols = [
        for (var i = 0; i < AppColors.pieces.length; i++) await symbol(toy, i),
      ];
      for (final (i, a) in symbols.indexed) {
        expect(a, isNotEmpty, reason: 'piece ${i + 1}');
        for (final (j, b) in symbols.indexed.take(i)) {
          final different = a.difference(b).length + b.difference(a).length;
          expect(
            different / a.union(b).length,
            greaterThan(0.2),
            reason: 'pieces ${j + 1} and ${i + 1}',
          );
        }
      }
    });
  }

  test('the symbol on a ball stays upright when the ball turns', () async {
    // Stripes: the one that looks like the strands of a net when it turns.
    final still = await symbol(Toy.hoops, 1);
    expect(still, isNotEmpty);
    expect(await symbol(Toy.hoops, 1, angle: 1), still);
  });

  test('a hoop is drawn with the rim of its tank, wide or narrow', () async {
    const hoop = Hoop(2.7, 6.6);
    for (final narrow in [false, true]) {
      final game = TankGame(
        TankConfig.hoops(
          hoops: const [hoop],
          pieceColors: const [0],
          narrow: narrow,
        ),
        skin: Skin.sunny,
      )..onGameResize(Vector2(360, 592));
      addTearDown(() => game.sim.dispose());
      // The near side of a rim [half] wide, a little before its right end.
      Future<bool> rimAt(double half) async => (await look(
        game,
        hoop.x + half * 0.966,
        hoop.y - 0.039,
        0.02,
      ))(AppColors.target).isNotEmpty;
      expect(await rimAt(hoopHalf), !narrow);
      expect(await rimAt(narrowHoopHalf), narrow);
    }
  });

  for (final toy in Toy.values) {
    test('$toy: a target for one colour shows that colour and its symbol, '
        'a target for every colour is white', () async {
      for (var color = 0; color < AppColors.pieces.length; color++) {
        // A spot of the peg or of the near side of the rim, between two
        // strands of the net, and the middle of the badge.
        final (
          (x, y),
          (badgeX, badgeY),
          (plainX, plainY),
          config,
        ) = switch (toy) {
          Toy.rings => (
            (2.0, 3.6),
            (2.0, 2.4 - TankTokens.badgeDrop),
            (4.1, 5.4),
            TankConfig.rings(
              pegs: [
                Peg(2.0, 2.4, 4.8, color: color),
                freeRings.pegs[1],
              ],
              pieceColors: const [0],
            ),
          ),
          Toy.hoops => (
            (1.2 + hoopHalf / 6, 4.6 - 0.148),
            (1.2, 4.6 - netDepth - TankTokens.badgeDrop),
            (4.8 + hoopHalf / 6, 5.5 - 0.148),
            TankConfig.hoops(
              hoops: [
                Hoop(1.2, 4.6, color: color),
                freeHoops.hoops[2],
              ],
              pieceColors: const [0],
            ),
          ),
        };
        final game = TankGame(config, skin: Skin.sunny)
          ..onGameResize(Vector2(360, 592));
        addTearDown(() => game.sim.dispose());
        final own = AppColors.pieces[color], reason = 'colour ${color + 1}';

        final target = await look(game, x, y, 0.06);
        expect(target(own), isNotEmpty, reason: reason);
        expect(target(AppColors.target), isEmpty, reason: reason);
        final plain = await look(game, plainX, plainY, 0.06);
        expect(plain(AppColors.target), isNotEmpty, reason: reason);
        expect(plain(own), isEmpty, reason: reason);
        if (toy == Toy.rings) {
          // The foot of the peg, beside the shaft.
          final foot = await look(game, 2.3, 2.4, 0.06);
          expect(foot(own), isNotEmpty, reason: reason);
          expect(foot(AppColors.target), isEmpty, reason: reason);
        }

        // Inside its rim, the badge has the symbol of a ball of that colour.
        final badge = (await look(game, badgeX, badgeY, 0.25))(
          AppColors.pieceSymbol,
        );
        final ball = await symbol(Toy.hoops, color, side: 0.25);
        expect(badge, isNotEmpty, reason: reason);
        final different =
            badge.difference(ball).length + ball.difference(badge).length;
        expect(different / ball.length, lessThan(0.02), reason: reason);

        // Nothing hangs under the other target.
        final under = await look(game, plainX, plainY - y + badgeY, 2 * ballR);
        expect(under(AppColors.pieceOutline), isEmpty, reason: reason);
        expect(under(AppColors.target), isEmpty, reason: reason);
      }
    });
  }
}
