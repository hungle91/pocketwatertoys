import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/theme/skins.dart';

void main() {
  setUpAll(initializeForge2D);

  for (final skin in Skin.values) {
    for (final held in [false, true]) {
      test('the ${held ? 'held' : 'idle'} pumps of ${skin.name} have a rim '
          'all around', () async {
        final game = TankGame(freeRings, skin: skin)
          ..onGameResize(Vector2(360, 592));
        addTearDown(() => game.sim.dispose());
        if (held) game.sim.press(0);

        final recorder = PictureRecorder();
        game.render(Canvas(recorder));
        final image = await recorder.endRecording().toImage(360, 592);
        final pixels = (await image.toByteData())!;
        Color at(Offset p) {
          final i = (p.dy.round() * 360 + p.dx.round()) * 4;
          final [r, g, b, a] = [
            for (var j = 0; j < 4; j++) pixels.getUint8(i + j),
          ];
          return Color.fromARGB(a, r, g, b);
        }

        // From the button outwards, the rim comes before the case.
        for (var angle = 0.0; angle < 2 * math.pi; angle += math.pi / 8) {
          final way = Offset.fromDirection(angle);
          final colors = [
            for (var d = 0.0; d < game.pumpRadius * 1.3; d++)
              at(game.pumpCenter(0) + way * d),
          ];
          final outside = colors.lastIndexWhere((c) => c == skin.button);
          expect(
            colors.skip(outside),
            contains(skin.buttonRim),
            reason: 'at ${(angle * 180 / math.pi).round()} degrees',
          );
        }
      });
    }
  }
}
