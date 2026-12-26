import 'dart:io';
import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/theme/skins.dart';

void main() {
  setUpAll(initializeForge2D);

  /// Draws [config] and counts the white pixels within 0.2 m of a point of the
  /// tank. Up there in open water, only a target is white.
  Future<int Function(double x, double y)> whiteIn(TankConfig config) async {
    final game = TankGame(config, skin: Skin.sunny)
      ..onGameResize(Vector2(360, 592));
    addTearDown(() => game.sim.dispose());
    final recorder = PictureRecorder();
    game.render(Canvas(recorder));
    final image = await recorder.endRecording().toImage(360, 592);
    final pixels = (await image.toByteData())!;
    return (x, y) {
      final at = game.toCanvas(x, y);
      final left = at.dx.round(), top = at.dy.round();
      final reach = (0.2 * game.metre).round();
      var count = 0;
      for (var py = top - reach; py <= top + reach; py++) {
        for (var px = left - reach; px <= left + reach; px++) {
          if (pixels.getUint32((py * 360 + px) * 4) == 0xFFFFFFFF) count++;
        }
      }
      return count;
    };
  }

  test('targets are drawn where the tank has them, and nowhere else', () async {
    const peg = Peg(3.0, 3.0, 5.4);
    var white = await whiteIn(
      TankConfig.rings(pegs: const [peg], pieceColors: const [0]),
    );
    expect(white(peg.x, (peg.base + peg.top) / 2), greaterThan(0));
    final freePeg = freeRings.pegs[0];
    expect(white(freePeg.x, (freePeg.base + freePeg.top) / 2), 0);

    const hoop = Hoop(3.0, 5.0);
    white = await whiteIn(
      TankConfig.hoops(hoops: const [hoop], pieceColors: const [0]),
    );
    expect(white(hoop.x, hoop.y), greaterThan(0));
    final freeHoop = freeHoops.hoops[0];
    expect(white(freeHoop.x, freeHoop.y), 0);
  });

  test('lib/game imports no service, no screen and no widget', () {
    final banned = RegExp(
      r'''^(import|export) ['"].*(services/|app/|main\.dart|'''
      r'flutter/(widgets|material|cupertino)\.dart|material_ui/)',
    );
    final found = [
      for (final f in Directory('lib/game').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          for (final (i, line) in f.readAsLinesSync().indexed)
            if (banned.hasMatch(line)) '${f.path}:${i + 1}: ${line.trim()}',
    ];
    expect(found, isEmpty);
  });
}
