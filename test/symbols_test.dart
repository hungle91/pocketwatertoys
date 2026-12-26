import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show Rot, initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:pocketwatertoys/theme/tokens.dart';

const _zoom = 3;

void main() {
  setUpAll(initializeForge2D);

  /// The white pixels of the piece with [color], turned by [angle] and alone in
  /// open water. Nothing else there is white, so this is what is left to tell
  /// it by once the colours are gone.
  Future<Set<(int, int)>> symbol(Toy toy, int color, {double angle = 0}) async {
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

    final area = Rect.fromCenter(
      center: game.toCanvas(3, 1.6),
      width: 1.2 * game.metre,
      height: 1.2 * game.metre,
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
    return {
      for (var y = 0; y < width; y++)
        for (var x = 0; x < width; x++)
          if (pixels.getUint32((y * width + x) * 4) == 0xFFFFFFFF) (x, y),
    };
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
}
