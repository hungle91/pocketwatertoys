import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/theme/backdrops.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:pocketwatertoys/theme/tokens.dart';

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

  test('a backdrop fills the tank, behind the pieces', () async {
    final recorder = PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFF00FF00), BlendMode.src);
    final green = await recorder.endRecording().toImage(2, 3);
    addTearDown(green.dispose);
    final game = TankGame(freeRings, skin: Skin.sunny)
      ..onGameResize(Vector2(360, 592))
      ..backdrop = green;
    addTearDown(() => game.sim.dispose());
    final drawn = PictureRecorder();
    game.render(Canvas(drawn));
    final image = await drawn.endRecording().toImage(360, 592);
    addTearDown(image.dispose);
    final pixels = (await image.toByteData())!;
    int at(double x, double y) {
      final p = game.toCanvas(x, y);
      return pixels.getUint32((p.dy.round() * 360 + p.dx.round()) * 4);
    }

    const water = 0x00FF00FF;
    for (final (x, y) in [(5.8, 8.0), (3.0, 4.5), (0.2, 2.5), (5.8, 1.5)]) {
      expect(at(x, y), water, reason: '$x, $y');
    }
    final peg = freeRings.pegs[0];
    expect(at(peg.x, (peg.base + peg.top) / 2), isNot(water));
  });

  test('the outline of the pieces stands out on every backdrop', () async {
    // docs/design-system.md, section 3.5.
    const least = 5.0;
    final outline = AppColors.pieceOutline.computeLuminance() + 0.05;
    for (final backdrop in Backdrop.values) {
      final asset = backdrop.asset;
      if (asset == null) continue;
      final codec = await instantiateImageCodec(File(asset).readAsBytesSync());
      final image = (await codec.getNextFrame()).image;
      addTearDown(image.dispose);
      expect(image.width * tankH, image.height * tankW, reason: asset);
      final bytes = (await image.toByteData())!.buffer.asUint8List();
      final colors = <int>{
        for (var i = 0; i < bytes.length; i += 4)
          bytes[i] << 16 | bytes[i + 1] << 8 | bytes[i + 2],
      };
      final darkest = colors
          .map((c) => Color(0xFF000000 | c).computeLuminance())
          .reduce(math.min);
      expect(
        (darkest + 0.05) / outline,
        greaterThanOrEqualTo(least),
        reason: asset,
      );
    }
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
