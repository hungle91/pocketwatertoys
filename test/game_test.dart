import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/theme/backdrops.dart';
import 'package:pocketwatertoys/theme/decors.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:pocketwatertoys/theme/tokens.dart';
import 'package:pocketwatertoys/theme/toy_art.dart';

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

  test('the outline in the picture of the floor follows its edge', () async {
    const zoom = 4;
    final codec = await instantiateImageCodec(File(floorArt).readAsBytesSync());
    final picture = (await codec.getNextFrame()).image;
    expect(
      Size(picture.width.toDouble(), picture.height.toDouble()),
      floorArtSize,
    );
    final game = TankGame(TankConfig.free(Toy.fishing), skin: Skin.sunny)
      ..onGameResize(Vector2(360, 592));
    addTearDown(() => game.sim.dispose());
    for (final p in game.sim.pieces) {
      p.body.setTransform(Vector2(3, 7), p.body.rotation);
    }
    Future<Color Function(int x, int y)> draw() async {
      final recorder = PictureRecorder();
      game.render(Canvas(recorder)..scale(zoom.toDouble()));
      final image = await recorder.endRecording().toImage(
        360 * zoom,
        592 * zoom,
      );
      final pixels = (await image.toByteData())!;
      return (x, y) =>
          Color(0xFF000000 | pixels.getUint32((y * 360 * zoom + x) * 4) >> 8);
    }

    // Without the picture the floor has one colour, so its edge is easy to find.
    final plain = await draw();
    game.floorPicture = picture;
    final drawn = await draw();
    final metre = game.metre * zoom;
    for (var x = 0.4; x < 5.7; x += 0.05) {
      if (nozzleX.any((n) => (x - n).abs() < 0.3)) continue;
      final px = (game.toCanvas(x, 0).dx * zoom).round();
      var edge = (game.toCanvas(x, 1).dy * zoom).round();
      while (plain(px, edge) != AppColors.tankFloor) {
        edge++;
      }
      bool dark(int y) => drawn(px, y).computeLuminance() < 0.12;
      final near = (0.015 * metre).round();
      final from = [
        for (var y = edge - near; y <= edge + near; y++)
          if (dark(y)) y,
      ].firstOrNull;
      expect(from, isNotNull, reason: 'no outline at the edge at x = $x');
      var to = from!;
      while (dark(to)) {
        to++;
      }
      expect(
        (to - from) / metre,
        inInclusiveRange(0.018, 0.05),
        reason: 'x = $x',
      );
    }
  });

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

    // The line of a lure, a metre above its hook.
    const lure = Lure(3.0, 5.0);
    white = await whiteIn(
      TankConfig.fishing(lures: const [lure], pieceColors: const [0]),
    );
    expect(white(lure.x - TankTokens.hookBend, lure.y + 1), greaterThan(0));
    final freeLure = freeFishing.lures[0];
    expect(white(freeLure.x - TankTokens.hookBend, freeLure.y + 1), 0);

    // The roof of a bank.
    const bank = Bank(3.0, 8.0);
    white = await whiteIn(
      TankConfig.coins(banks: const [bank], pieceColors: const [0]),
    );
    expect(white(bank.x, bank.y - 0.2), greaterThan(0));
    final freeBank = freeCoins.banks[0];
    expect(white(freeBank.x, freeBank.y - 0.2), 0);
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

  test('a decor is seen on the case and the pumps of every skin, and keeps '
      'ink and rims readable', () async {
    // docs/design-system.md, section 3.4.
    const leastInk = 4.5, leastRim = 3.0;
    const width = 360, height = 592;
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
      return math.max(x / y, y / x);
    }

    for (final skin in Skin.values) {
      Future<(List<int> panel, List<int> cap, Set<int> edges)> draw(
        Decor decor, {
        bool printed = true,
      }) async {
        final game = TankGame(freeRings, skin: skin, decor: decor)
          ..onGameResize(Vector2(width * 1.0, height * 1.0));
        addTearDown(() => game.sim.dispose());
        final recorder = PictureRecorder();
        final canvas = Canvas(recorder)
          ..drawColor(skin.caseColor, BlendMode.src);
        printed ? game.render(canvas) : game.renderToy(canvas);
        final image = await recorder.endRecording().toImage(width, height);
        addTearDown(image.dispose);
        final pixels = (await image.toByteData())!;
        int at(int x, int y) => pixels.getUint32((y * width + x) * 4) >> 8;
        // Below the frame of the tank and its shadow, which are darker.
        final below =
            game.toCanvas(0, 0).dy +
            TankTokens.frameDp +
            MouldTokens.frame +
            MouldTokens.shadowDrop +
            3 * MouldTokens.shadowBlur;
        final panel = <int>[], cap = <int>[];
        for (var y = below.ceil(); y < height; y++) {
          for (var x = 0; x < width; x++) {
            final away = [
              for (final pump in [0, 1])
                (game.pumpCenter(pump) - Offset(x + 0.5, y + 0.5)).distance,
            ].reduce(math.min);
            if (away > game.pumpRadius * 1.15) panel.add(at(x, y));
            if (away < game.pumpRadius * 0.8) cap.add(at(x, y));
          }
        }
        return (
          panel,
          cap,
          {
            for (var y = 0; y < 8; y++)
              for (var x = 0; x < 24; x++) ...[
                at(x, y),
                at(width - 1 - x, y),
                at(x, height - 1 - y),
                at(width - 1 - x, height - 1 - y),
              ],
          },
        );
      }

      final (_, plainCap, _) = await draw(Decor.plain);
      for (final decor in Decor.values) {
        final reason = '${skin.name}, ${decor.name}';
        final (panel, cap, edges) = await draw(decor);
        final (bare, _, _) = await draw(decor, printed: false);
        expect(panel, isNot(bare), reason: '$reason: no print on the case');
        if (decor != Decor.plain) {
          expect(cap, isNot(plainCap), reason: reason);
        }
        for (final pixel in panel.toSet()) {
          final color = Color(0xFF000000 | pixel);
          expect(
            contrast(AppColors.ink, color),
            greaterThanOrEqualTo(leastInk),
            reason: reason,
          );
          expect(
            contrast(skin.buttonRim, color),
            greaterThanOrEqualTo(leastRim),
            reason: reason,
          );
        }
        // The play bar above and the safe area below are plain, so the print
        // is as good as gone in the corners.
        for (final pixel in edges) {
          expect(
            contrast(skin.caseColor, Color(0xFF000000 | pixel)),
            lessThan(1.1),
            reason: reason,
          );
        }
      }
    }
  });

  test(
    'every skin has a print of its own, and every decor replaces it',
    () async {
      const side = 120;
      final seen = <String>{};
      for (final skin in Skin.values) {
        for (final decor in Decor.values) {
          final recorder = PictureRecorder();
          decor.paintCase(
            Canvas(recorder)..drawColor(skin.caseColor, BlendMode.src),
            const Size.square(side * 1.0),
            skin,
          );
          final image = await recorder.endRecording().toImage(side, side);
          addTearDown(image.dispose);
          final pixels = (await image.toByteData())!;
          final plastic = pixels.getUint32(0);
          final shape = [
            for (var i = 0; i < side * side; i++)
              pixels.getUint32(i * 4) == plastic ? 0 : 1,
          ].join();
          expect(shape, contains('1'), reason: '${skin.name}, ${decor.name}');
          // The other decors look the same on every skin, so they add one each.
          seen.add(shape);
        }
      }
      expect(seen, hasLength(Skin.values.length + Decor.values.length - 1));
    },
  );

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
