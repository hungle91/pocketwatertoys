import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show Rot, initializeForge2D;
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

  /// A round of [toy] on a tank with one target in the middle, its first piece
  /// in place there and [others] more.
  TankGame inPlace(
    Toy toy, {
    int others = 1,
    bool reduceMotion = false,
    void Function()? onNearMiss,
  }) {
    final colors = [for (var i = 0; i <= others; i++) i];
    final config = switch (toy) {
      Toy.rings => TankConfig.rings(
        pegs: const [Peg(3, 3, 5.4)],
        pieceColors: colors,
      ),
      Toy.hoops => TankConfig.hoops(
        hoops: const [Hoop(3, 5)],
        pieceColors: colors,
      ),
      Toy.fishing => TankConfig.fishing(
        lures: const [Lure(3, 5)],
        pieceColors: colors,
      ),
      Toy.coins => TankConfig.coins(
        banks: const [Bank(3, 5)],
        pieceColors: colors,
      ),
    };
    // The same bubbles on every run.
    final game =
        TankGame(
            config,
            skin: Skin.sunny,
            random: math.Random(1),
            onNearMiss: onNearMiss,
          )
          ..onGameResize(Vector2(360, 592))
          ..reduceMotion = reduceMotion;
    addTearDown(() => game.sim.dispose());
    final (at, angle) = switch (toy) {
      Toy.rings => (Vector2(3, 3.5), 0.0),
      Toy.hoops => (Vector2(3, 3.7), 0.0),
      Toy.fishing => (Vector2(3, 5 - fishMouth), math.pi / 2),
      Toy.coins => (Vector2(3, 5 + coinTip), math.pi / 2),
    };
    game.sim.pieces.first.body.setTransform(at, Rot.fromAngle(angle));
    return game;
  }

  /// The same round when that piece has just landed.
  TankGame landed(Toy toy, {int others = 1, bool reduceMotion = false}) {
    final game = inPlace(toy, others: others, reduceMotion: reduceMotion);
    for (var i = 0; game.scored.value == 0; i++) {
      expect(i, lessThan(300), reason: '${toy.name}: nothing landed');
      game.update(1 / 60);
    }
    return game;
  }

  /// Keeps the first piece of [game] still for [share] of the time it has to
  /// stay in place.
  void hold(TankGame game, double share) {
    final body = game.sim.pieces.first.body;
    final at = body.position.clone(), turn = body.rotation;
    while (game.sim.holdOn(0) < share) {
      game.update(1 / 60);
      body
        ..setTransform(at, turn)
        ..linearVelocity = Vector2.zero()
        ..angularVelocity = 0;
    }
  }

  /// The pixels that [draw] makes, [zoom] times as large as on the screen.
  Future<Uint32List> pixelsOf(
    void Function(Canvas canvas) draw, {
    int zoom = 1,
  }) async {
    final recorder = PictureRecorder();
    draw(Canvas(recorder)..scale(zoom.toDouble()));
    final image = await recorder.endRecording().toImage(360 * zoom, 592 * zoom);
    addTearDown(image.dispose);
    return (await image.toByteData())!.buffer.asUint32List();
  }

  /// The width and the height together of the red piece, the first one. What is
  /// red stays so under a bubble, but for the thin rim of the bubble.
  Future<int> sizeOfFirst(
    TankGame game,
    void Function(Canvas canvas) draw,
  ) async {
    const zoom = 2, width = 360 * zoom;
    final pixels = (await pixelsOf(draw, zoom: zoom)).buffer.asUint8List();
    // The pumps are red too.
    final end = (game.toCanvas(0, 0).dy * zoom).floor() * width;
    var left = width, top = end, right = 0, bottom = 0;
    for (var i = 0; i < end; i++) {
      final red = pixels[4 * i];
      final other = math.max(pixels[4 * i + 1], pixels[4 * i + 2]);
      if (red - other < 80) continue;
      left = math.min(left, i % width);
      right = math.max(right, i % width);
      top = math.min(top, i ~/ width);
      bottom = math.max(bottom, i ~/ width);
    }
    return right - left + bottom - top;
  }

  /// The size of the first piece on the screen as a share of its own, every
  /// [every] frames from its landing to the end of the pop.
  Future<List<double>> sizesAfterLanding(TankGame game, {int every = 2}) async {
    final still = await sizeOfFirst(game, game.renderToy);
    expect(still, greaterThan(40));
    return [
      for (var i = 0; i <= 18; i++, game.update(1 / 60))
        if (i % every == 0) await sizeOfFirst(game, game.render) / still,
    ];
  }

  // A rim hides a few hundredths of a piece at most, and adds nothing.
  final itsOwn = inInclusiveRange(0.9, 1.005);

  for (final toy in Toy.values) {
    test('${toy.name}: a piece that has landed pops, and only then', () async {
      final sizes = await sizesAfterLanding(landed(toy));
      expect(sizes.first, closeTo(0.6, 0.06));
      expect(sizes.reduce(math.max), greaterThan(1.005));
      expect(sizes.last, itsOwn);
    });
  }

  for (final toy in Toy.values) {
    test('${toy.name}: a light grows around the target while a piece is in '
        'place, seen without colours too', () async {
      final game = inPlace(toy);

      /// The pixels above the pumps that the light changes, and how many of
      /// them it makes at least three times as dark or as bright.
      Future<(int, int)> light() async {
        final lit = await pixelsOf(game.render);
        final plain = await pixelsOf(game.renderToy);
        double luminance(int pixel) => Color.fromARGB(
          255,
          pixel & 0xFF,
          pixel >> 8 & 0xFF,
          pixel >> 16 & 0xFF,
        ).computeLuminance();
        final end = game.toCanvas(0, 0).dy.floor() * 360;
        final start = (game.toCanvas(0, tankH).dy.ceil() + 1) * 360;
        var changed = 0, strong = 0;
        for (var i = start; i < end; i++) {
          final x = i % 360;
          if (x < game.toCanvas(0.1, 0).dx || x > game.toCanvas(5.9, 0).dx) {
            continue;
          }
          if (lit[i] == plain[i]) continue;
          changed++;
          final (a, b) = (luminance(lit[i]) + 0.05, luminance(plain[i]) + 0.05);
          if (math.max(a / b, b / a) >= 3) strong++;
        }
        return (changed, strong);
      }

      expect(await light(), (0, 0));
      if (toy == Toy.fishing) {
        // Still in reach, but low enough not to hide the hook.
        game.sim.pieces.first.body.setTransform(
          Vector2(3, 4.75 - fishMouth),
          Rot.fromAngle(math.pi / 2),
        );
        // Nothing is in front of this light to hide where it starts.
        hold(game, 0.05);
        expect((await light()).$1, lessThan(15));
      }
      var before = 0;
      for (final share in [0.3, 0.6, 0.9]) {
        hold(game, share);
        final (changed, strong) = await light();
        expect(changed, greaterThan(before + 20), reason: '$share');
        // Small at first, and thin where the hook is in front of it.
        if (share > 0.5) expect(strong, greaterThan(40), reason: '$share');
        before = changed;
      }

      // It goes out again.
      game.sim.pieces.first.body.setTransform(
        Vector2(5.5, 8.3),
        Rot.identity(),
      );
      for (var i = 0; i < 30; i++) {
        game.update(1 / 60);
      }
      expect(await light(), (0, 0));
    });

    test('${toy.name}: a near miss shakes the target, but not with reduced '
        'motion', () async {
      for (final reduceMotion in [false, true]) {
        var told = 0;
        final game = inPlace(
          toy,
          reduceMotion: reduceMotion,
          onNearMiss: () => told++,
        );

        /// Where the middle of the white target is, in pixels.
        Future<double> middle(void Function(Canvas canvas) draw) async {
          const zoom = 2, width = 360 * zoom;
          final pixels = await pixelsOf(draw, zoom: zoom);
          final from = game.toCanvas(2.2, 7), to = game.toCanvas(3.8, 3);
          var sum = 0, count = 0;
          for (var y = (from.dy * zoom).round(); y < to.dy * zoom; y++) {
            for (var x = (from.dx * zoom).round(); x < to.dx * zoom; x++) {
              if (pixels[y * width + x] != 0xFFFFFFFF) continue;
              sum += x;
              count++;
            }
          }
          expect(count, greaterThan(20));
          return sum / count;
        }

        hold(game, 0.7);
        expect(told, 0);
        game.sim.pieces.first.body.setTransform(
          Vector2(5.5, 8.3),
          Rot.identity(),
        );
        final still = await middle(game.renderToy);
        final moved = <double>[];
        for (var i = 0; i < 24; i++) {
          game.update(1 / 60);
          moved.add(await middle(game.render) - still);
          expect(await middle(game.renderToy), closeTo(still, 0.01));
        }
        expect(told, 1);
        if (reduceMotion) {
          expect(moved, everyElement(closeTo(0, 0.01)));
        } else {
          expect(moved.reduce(math.min), lessThan(-1));
          expect(moved.reduce(math.max), greaterThan(1));
        }
        expect(moved.last, closeTo(0, 0.01));
      }
    });
  }

  test('no light stays behind when a fish takes the hook along', () async {
    final game = inPlace(Toy.fishing);
    Future<int> gold() async {
      final bytes = ByteData(
        4,
      )..setUint32(0, AppColors.targetGlow.toARGB32() << 8 & 0xFFFFFFFF | 0xFF);
      final color = bytes.buffer.asUint32List().single;
      return (await pixelsOf(game.render)).where((p) => p == color).length;
    }

    hold(game, 0.9);
    expect(await gold(), greaterThan(0));
    while (game.sim.scored == 0) {
      game.update(1 / 60);
    }
    expect(await gold(), 0);
  });

  test('bubbles burst out where a piece lands, half as many with reduced '
      'motion', () async {
    final game = landed(Toy.rings);
    final few = landed(Toy.rings, reduceMotion: true);
    // No pump was pressed, so there are no others.
    expect(game.bubbleCount, greaterThan(8));
    expect(few.bubbleCount, game.bubbleCount / 2);

    for (var i = 0; i < 6; i++) {
      game.update(1 / 60);
    }
    final seen = await pixelsOf(game.render);
    final without = await pixelsOf(game.renderToy);
    final at = game.toCanvas(3, game.sim.pieces.first.body.position.y);
    var left = 0, right = 0;
    for (var i = 0; i < seen.length; i++) {
      // Above the pumps, as the print of the case is not in [without].
      final x = i % 360 - at.dx, y = i ~/ 360 - at.dy;
      if (x.abs() > 1.5 * game.metre || y.abs() > 1.5 * game.metre) continue;
      if (seen[i] != without[i]) x < 0 ? left++ : right++;
    }
    expect(left, greaterThan(50));
    expect(right, greaterThan(50));
  });

  test('with reduced motion no piece pops', () async {
    for (final toy in Toy.values) {
      final sizes = await sizesAfterLanding(
        landed(toy, reduceMotion: true),
        every: 3,
      );
      expect(sizes, everyElement(itsOwn), reason: toy.name);
    }
  });

  test('after the last piece bubbles rise all over the tank before the result '
      'card comes', () async {
    final game = landed(Toy.rings, others: 0);
    expect(game.done.value, isTrue);
    final few = landed(Toy.rings, others: 0, reduceMotion: true);
    expect(few.bubbleCount, game.bubbleCount / 2);

    // Ninths of the tank in which a bubble was seen by then.
    final seen = <(int, int)>{};
    final wait = Motion.finale.inMilliseconds * 60 ~/ 1000;
    for (var i = 0; i <= wait; i++) {
      if (i % 8 == 0) {
        final now = await pixelsOf(game.render);
        final without = await pixelsOf(game.renderToy);
        final corner = game.toCanvas(0, tankH), metre = game.metre;
        for (var p = 0; p < now.length; p++) {
          final x = (p % 360 - corner.dx) / metre * 3 / tankW;
          final y = (p ~/ 360 - corner.dy) / metre * 3 / tankH;
          if (x < 0 || x >= 3 || y < 0 || y >= 3) continue;
          if (now[p] != without[p]) seen.add((x.floor(), y.floor()));
        }
      }
      game.update(1 / 60);
    }
    expect(seen, hasLength(9));
  });

  test('the effects never draw more bubbles than both pumps do', () {
    for (final reduceMotion in [false, true]) {
      final game = landed(Toy.hoops, others: 1, reduceMotion: reduceMotion);
      final most = reduceMotion ? 80 : 160;
      game.sim.pieces.last.body.setTransform(Vector2(3, 3.7), Rot.identity());
      for (var i = 0; i < 300; i++) {
        for (final pump in game.sim.pumps) {
          pump
            ..held = true
            ..air = 1;
        }
        game.update(1 / 60);
        expect(game.bubbleCount, lessThanOrEqualTo(most));
      }
      expect(game.done.value, isTrue);
    }
  });

  test('the picture of a round has no effects', () async {
    for (final toy in Toy.values) {
      for (final others in [0, 1]) {
        final game = landed(toy, others: others);
        // The same round without a landing, as it is restored.
        final again = TankGame(
          game.config,
          skin: Skin.sunny,
          saved: game.sim.save(),
        )..onGameResize(Vector2(360, 592));
        addTearDown(() => again.sim.dispose());
        final reason = '${toy.name}, $others others';
        expect(
          await pixelsOf(again.render),
          isNot(await pixelsOf(game.render)),
        );
        expect(again.bubbleCount, 0, reason: reason);
        final plain = await pixelsOf(again.renderToy);
        expect(await pixelsOf(game.renderToy), plain, reason: reason);
        // Nothing pops in it either.
        expect(
          await sizeOfFirst(again, again.render),
          await sizeOfFirst(again, again.renderToy),
          reason: reason,
        );
      }
    }
  });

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
          // Not to the last pixel: the softest edges are lost in some colours.
          int apart(String other) => [
            for (var i = 0; i < shape.length; i++)
              if (shape[i] != other[i]) i,
          ].length;
          if (!seen.any((other) => apart(other) < side)) seen.add(shape);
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
