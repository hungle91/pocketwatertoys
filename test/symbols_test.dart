import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart' show Rot, initializeForge2D;
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/theme/decors.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:pocketwatertoys/theme/tokens.dart';
import 'package:pocketwatertoys/theme/toy_art.dart';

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

/// White or the piece colour that [game] draws most nearly at a point of its
/// tank.
Future<Color> nearest(TankGame game, double x, double y) async {
  final recorder = PictureRecorder();
  final at = game.toCanvas(x, y);
  game.render(Canvas(recorder)..translate(-at.dx, -at.dy));
  final image = await recorder.endRecording().toImage(1, 1);
  final pixel = (await image.toByteData())!;
  image.dispose();
  double off(Color color) =>
      (color.r * 255 - pixel.getUint8(0)).abs() +
      (color.g * 255 - pixel.getUint8(1)).abs() +
      (color.b * 255 - pixel.getUint8(2)).abs();
  return [
    AppColors.target,
    ...AppColors.pieces,
  ].reduce((a, b) => off(b) < off(a) ? b : a);
}

/// How bright [game] draws each pixel in a square of [side] metres around a point
/// of its tank.
Future<List<double>> brightness(
  TankGame game,
  double x,
  double y, [
  double side = 1.2,
]) async {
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
  image.dispose();
  return [
    for (var i = 0; i < width * width; i++)
      Color(0xFF000000 | pixels.getUint32(i * 4) >> 8).computeLuminance(),
  ];
}

void main() {
  late final Image rings, hoops, fishing, coins;
  setUpAll(() async {
    await initializeForge2D();
    Future<Image> load(String asset) async {
      final codec = await instantiateImageCodec(File(asset).readAsBytesSync());
      return (await codec.getNextFrame()).image;
    }

    rings = await load(ringsArt);
    hoops = await load(hoopsArt);
    coins = await load(coinArt);
    fishing = await load(fishingArt);
  });

  /// A game with the piece of [color], turned by [angle], alone in open water
  /// at (3, 1.6).
  TankGame alone(Toy toy, int color, {double angle = 0, Decor? decor}) {
    final colors = [for (var i = 0; i < AppColors.pieces.length; i++) i];
    final game = TankGame(
      switch (toy) {
        Toy.rings => TankConfig.rings(
          pegs: freeRings.pegs,
          pieceColors: colors,
        ),
        Toy.hoops => TankConfig.hoops(
          hoops: freeHoops.hoops,
          pieceColors: colors,
        ),
        Toy.fishing => TankConfig.fishing(
          lures: freeFishing.lures,
          pieceColors: colors,
        ),
        // Without the lowest bank, which is white beside that open water.
        Toy.coins => TankConfig.coins(
          banks: freeCoins.banks.sublist(1),
          pieceColors: colors,
        ),
      },
      skin: Skin.sunny,
      decor: decor ?? Decor.plain,
    )..onGameResize(Vector2(360, 592));
    game.art = switch (toy) {
      Toy.hoops => hoops,
      Toy.fishing => fishing,
      Toy.coins => coins,
      Toy.rings => rings,
    };
    addTearDown(() => game.sim.dispose());
    for (final p in game.sim.pieces) {
      p.body.setTransform(Vector2(3, 8.5), const Rot.identity());
    }
    game.sim.pieces
        .firstWhere((p) => p.color == color)
        .body
        .setTransform(Vector2(3, 1.6), Rot.fromAngle(angle));
    return game;
  }

  /// The white pixels of the piece with [color]. Nothing else there is white, so
  /// this is what is left to tell it by once the colours are gone.
  Future<Set<(int, int)>> symbol(
    Toy toy,
    int color, {
    double angle = 0,
    double side = 1.2,
    Decor? decor,
  }) async => (await look(
    alone(toy, color, angle: angle, decor: decor),
    3,
    1.6,
    side,
  ))(AppColors.pieceSymbol);

  for (final toy in Toy.values) {
    // One test for each colour: Box2D has no room for all their worlds at once.
    for (var color = 0; color < AppColors.pieces.length; color++) {
      test('$toy, colour ${color + 1}: a decor only darkens a piece, around its '
          'symbol', () async {
        final own = AppColors.pieces[color].computeLuminance();
        for (final angle in [0.0, 0.8]) {
          final plain = await brightness(
            alone(toy, color, angle: angle),
            3,
            1.6,
          );
          final white = await symbol(toy, color, angle: angle);
          for (final decor in Decor.values.skip(1)) {
            final reason = '${decor.name}, colour ${color + 1}, $angle';
            final decorated = await brightness(
              alone(toy, color, angle: angle, decor: decor),
              3,
              1.6,
            );
            var darker = 0;
            for (final (i, light) in decorated.indexed) {
              // Where a print meets the outline, the two may blend to more than
              // the outline had, but never to more than the plain piece.
              expect(
                light,
                lessThan(math.max(plain[i], own) + 0.01),
                reason: reason,
              );
              if (light < plain[i] - 0.01) darker++;
            }
            expect(darker, greaterThan(50), reason: reason);
            expect(
              await symbol(toy, color, angle: angle, decor: decor),
              white,
              reason: reason,
            );
          }
        }
      });
    }
  }

  for (final (toy, decor) in [
    for (final toy in Toy.values)
      for (final decor in Decor.values) (toy, decor),
  ]) {
    test('$toy, ${decor.name}: pieces can be told apart without their '
        'colours', () async {
      final symbols = [
        for (var i = 0; i < AppColors.pieces.length; i++)
          await symbol(toy, i, decor: decor),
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

  test(
    'the pictures of a peg and a ring have the size that the physics has',
    () async {
      expect(
        (rings.width, rings.height),
        (ringsArtSize.width, ringsArtSize.height),
      );
      final pixels = (await rings.toByteData())!;
      bool solid(Rect part, double x, double y) {
        final at = part.topLeft + Offset(x * part.width, y * part.height);
        final pixel = at.dy.floor() * rings.width + at.dx.floor();
        return pixels.getUint8(pixel * 4 + 3) > 127;
      }

      // Across the shaft and across the foot, and up to the tip.
      const width = 2 * (pegFootHalf + pegFootR);
      const height = 2.4 + pegR + pegFootR;
      for (final side in [-1, 1]) {
        bool shaft(double x) => solid(pegInArt, 0.5 + side * x / width, 0.5);
        expect(shaft(pegR - 0.02), isTrue);
        expect(shaft(pegR + 0.02), isFalse);
        bool foot(double x) =>
            solid(pegInArt, 0.5 + side * x / width, 1 - pegFootR / height);
        expect(foot(width / 2 - 0.02), isTrue);
      }
      expect(solid(pegInArt, 0.5, 0.02 / height), isTrue);

      // A ring at its middle: the band, and the hole that the peg goes through.
      const half = ringHalf + ringTube;
      for (final side in [-1, 1]) {
        bool band(double x) =>
            solid(ringInArt, 0.5 + side * x / (2 * half), 0.5);
        expect(band(half - 0.02), isTrue);
        expect(band(ringHalf - ringTube + 0.02), isTrue);
        expect(band(ringHalf - ringTube - 0.02), isFalse);
      }
      expect(solid(ringInArt, 0.5, 0.5), isFalse);
    },
  );

  test('the picture of a hoop has the rim and the net of its tank', () async {
    const hoop = Hoop(3.0, 6.6);
    for (final narrow in [false, true]) {
      final game =
          TankGame(
              TankConfig.hoops(
                hoops: const [hoop],
                pieceColors: const [0],
                narrow: narrow,
              ),
              skin: Skin.sunny,
            )
            ..onGameResize(Vector2(360, 592))
            ..art = hoops;
      addTearDown(() => game.sim.dispose());
      Future<bool> dark(double x, double down) async => (await brightness(
        game,
        hoop.x + x,
        hoop.y - down,
        0.05,
      )).any((light) => light < 0.1);

      for (final side in [-1, 1]) {
        // The outer edge of the rim, half its thickness past the middle.
        for (final (half, own) in [
          (hoopHalf, !narrow),
          (narrowHoopHalf, narrow),
        ]) {
          expect(await dark(side * (half + 0.055), 0), own, reason: '$narrow');
        }
        // The net keeps to its walls, and its lower end is as wide as ever.
        for (final down in [0.6, 1.0, 1.4, 1.7]) {
          final rim = narrow ? narrowHoopHalf : hoopHalf;
          final wall = rim + (netBottomHalf - rim) * down / netDepth;
          expect(await dark(side * wall, down), isTrue, reason: '$down');
          expect(
            await dark(side * (wall + 0.1), down),
            isFalse,
            reason: '$down',
          );
        }
      }
      // The base closes the net.
      expect(await dark(0.1, TankTokens.netBaseDrop), isTrue);
    }
  });

  for (final pictured in [false, true]) {
    test(
      '${pictured ? 'pictured' : 'drawn'}: a decor floats on the line of a lure, and only a decor',
      () async {
        const lure = Lure(3.0, 5.0);
        for (final decor in Decor.values) {
          final game = TankGame(
            TankConfig.fishing(lures: const [lure], pieceColors: const [0]),
            skin: Skin.sunny,
            decor: decor,
          )..onGameResize(Vector2(360, 592));
          if (pictured) game.art = fishing;
          addTearDown(() => game.sim.dispose());
          // Beside the line, where only the float is white.
          final white = (await look(
            game,
            lure.x -
                (pictured ? TankTokens.hookRingX : TankTokens.hookBend) +
                0.06,
            lure.y + TankTokens.floatLift,
            0.04,
          ))(AppColors.target);
          expect(white.isNotEmpty, decor != Decor.plain, reason: decor.name);
        }
      },
    );
  }

  test('the picture of a fish stays on the bar that the physics has', () async {
    expect(
      (fishing.width, fishing.height),
      (fishingArtSize.width, fishingArtSize.height),
    );
    final pixels = (await fishing.toByteData())!;
    final metre = fishInArt.width / (2 * fishMouth);
    expect(fishInArt.height / metre, closeTo(2 * fishR, 0.001));
    var left = 0.0, right = 0.0, top = 0.0, bottom = 0.0;
    for (var py = 0; py < fishInArt.height; py++) {
      for (var px = 0; px < fishInArt.width; px++) {
        if (pixels.getUint8((py * fishing.width + px) * 4 + 3) < 128) continue;
        final x = (px + 0.5) / metre - fishMouth;
        final y = (py + 0.5) / metre - fishR;
        final past = Offset(x - x.clamp(-fishHalf, fishHalf), y).distance;
        expect(past, lessThan(fishR + 0.02), reason: '$x, $y');
        left = math.min(left, x);
        right = math.max(right, x);
        top = math.min(top, y);
        bottom = math.max(bottom, y);
      }
    }
    expect(left, closeTo(-fishMouth, 0.04));
    expect(right, closeTo(fishMouth, 0.01));
    expect(top, closeTo(-fishR, 0.01));
    expect(bottom, closeTo(fishR, 0.01));
  });

  test('the bend of the picture of a hook is around its lure', () async {
    const lure = Lure(3.0, 5.0);
    final game =
        TankGame(
            TankConfig.fishing(lures: const [lure], pieceColors: const [0]),
            skin: Skin.sunny,
          )
          ..onGameResize(Vector2(360, 592))
          ..art = fishing;
    addTearDown(() => game.sim.dispose());
    // Open water at the lure, dark outlines to its left, right and below.
    Future<double> darkest(double x, double y) async {
      final area = await brightness(game, x, y, 0.06);
      return area.reduce(math.min);
    }

    expect(await darkest(lure.x, lure.y), greaterThan(0.3));
    const bend = TankTokens.hookRingX;
    for (final (x, y) in [(-bend, 0.0), (bend, 0.0), (0.0, -bend)]) {
      expect(await darkest(lure.x + x, lure.y + y), lessThan(0.1));
    }
  });

  test('a decor tops a target in the colour of that target', () async {
    const own = 2;
    for (final decor in Decor.values.skip(1)) {
      for (final color in [null, own]) {
        for (final (config, x, y) in [
          (
            TankConfig.rings(
              pegs: [Peg(3, 3, 5.4, color: color)],
              pieceColors: const [0],
            ),
            3 + 0.13,
            5.4 + 0.05,
          ),
          for (final side in [-1, 1])
            (
              TankConfig.hoops(
                hoops: [Hoop(3, 5, color: color)],
                pieceColors: const [0],
              ),
              3 + side * (hoopHalf + 0.09),
              5.0,
            ),
        ]) {
          Future<Set<(int, int)> Function(Color)> draw(Decor decor) {
            final game = TankGame(config, skin: Skin.sunny, decor: decor)
              ..onGameResize(Vector2(360, 592));
            addTearDown(() => game.sim.dispose());
            return look(game, x, y, 0.16);
          }

          final plain = await draw(Decor.plain), seen = await draw(decor);
          final reason = '${decor.name}, ${config.toy.name}, $color';
          final (fill, other) = color == null
              ? (AppColors.target, AppColors.pieces[own])
              : (AppColors.pieces[own], AppColors.target);
          // The peg and the rim have both colours without a decor too.
          for (final of in [fill, AppColors.pieceOutline]) {
            expect(seen(of).difference(plain(of)), isNotEmpty, reason: reason);
          }
          expect(seen(other), isEmpty, reason: reason);
        }
      }
    }
  });

  test('a decor marks the roof of a bank, and only a decor', () async {
    const bank = Bank(3.0, 5.0);
    for (final decor in Decor.values) {
      final game = TankGame(
        TankConfig.coins(banks: const [bank], pieceColors: const [0]),
        skin: Skin.sunny,
        decor: decor,
      )..onGameResize(Vector2(360, 592));
      addTearDown(() => game.sim.dispose());
      // The middle of the roof, below the mark of the slot: white without one.
      final seen = await look(
        game,
        bank.x,
        bank.y - TankTokens.roofDecorDrop,
        2 * TankTokens.roofDecorTop,
      );
      expect(seen(AppColors.target), isNotEmpty, reason: decor.name);
      expect(
        seen(AppColors.pieceOutline).isNotEmpty,
        decor != Decor.plain,
        reason: decor.name,
      );
    }
  });

  test('the picture of a bank has the outline that the physics has', () async {
    expect(
      (coins.width, coins.height),
      (coinArtSize.width, coinArtSize.height),
    );
    final pixels = (await coins.toByteData())!;
    final metre = bankInArt.width / (2 * bankHalf);
    bool solid(double x, double down) {
      final px = ((x + bankHalf) * metre).floor(), py = (down * metre).floor();
      return pixels.getUint8((py * coins.width + px) * 4 + 3) > 127;
    }

    // Within 0.05 m of the roof and the walls, but for the round corners.
    const off = 0.05;
    for (var down = 0.1; down < 1.6; down += 0.05) {
      final half = math.min(bankHalf, bankHalf * down / roofRise);
      for (final side in [-1, 1]) {
        expect(solid(side * (half - off), down), isTrue, reason: '$down');
        if (half + off < bankHalf) {
          expect(solid(side * (half + off), down), isFalse, reason: '$down');
        }
      }
    }
    // The window, where the coins are seen.
    expect(solid(0, 1), isFalse);
  });

  for (final pictured in [false, true]) {
    test(
      '${pictured ? 'pictured' : 'drawn'}: a coin in a bank is seen through its glass, one on its way in '
      'only above the slot',
      () async {
        final game = TankGame(freeCoins, skin: Skin.sunny)
          ..onGameResize(Vector2(360, 592));
        if (pictured) game.art = coins;
        addTearDown(() => game.sim.dispose());
        final bank = freeCoins.banks[0];
        final coin = game.sim.pieces.first;
        final own = AppColors.pieces[coin.color];
        Future<bool> ownAt(double x, double y) async =>
            (await look(game, x, y, 0.06))(own).isNotEmpty;

        // On edge on the slot, then scored: beside the roof it is hidden.
        coin.body.setTransform(
          Vector2(bank.x, bank.y + coinTip),
          Rot.fromAngle(math.pi / 2),
        );
        for (var i = 0; i < 20; i++) {
          game.sim.step(1 / 60);
        }
        expect(coin.scored, isTrue);
        coin.body.setTransform(
          Vector2(bank.x, bank.y - 0.1),
          const Rot.identity(),
        );
        expect(await ownAt(bank.x + 0.25, bank.y - 0.1), isFalse);

        for (var i = 0; i < 120; i++) {
          game.sim.step(1 / 60);
        }
        expect(coin.landed, isTrue);
        final at = coin.body.position;
        expect(await ownAt(at.x + 0.2, at.y + 0.05), isTrue);
      },
    );
  }

  test('a decor marks the picture of a bank below its window, and only a '
      'decor', () async {
    const bank = Bank(3.0, 5.0);
    for (final decor in Decor.values) {
      final game =
          TankGame(
              TankConfig.coins(banks: const [bank], pieceColors: const [0]),
              skin: Skin.sunny,
              decor: decor,
            )
            ..onGameResize(Vector2(360, 592))
            ..art = coins;
      addTearDown(() => game.sim.dispose());
      final seen = await look(
        game,
        bank.x,
        bank.y - TankTokens.bankDecorDrop,
        2 * TankTokens.bankDecorTop,
      );
      expect(
        seen(AppColors.target).isNotEmpty,
        decor != Decor.plain,
        reason: decor.name,
      );
    }
  });

  for (final (toy, pictured) in [
    for (final toy in Toy.values) ...[(toy, false), (toy, true)],
  ]) {
    test(
      '$toy${pictured ? ', pictured' : ''}: a target for one colour shows that colour and its symbol, '
      'a target for every colour is white',
      () async {
        for (var color = 0; color < AppColors.pieces.length; color++) {
          // A spot of the peg, of the near side of the rim between two strands
          // of the net, of the shank of the hook or of the bottom of the bank,
          // and the middle of the badge.
          final shank = pictured ? TankTokens.hookRingX : TankTokens.hookBend;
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
            Toy.fishing => (
              (1.2 - shank, 5.1),
              (1.2, 5.0 - TankTokens.hookBadgeDrop - TankTokens.badgeDrop),
              (4.8 - shank, 4.1),
              TankConfig.fishing(
                lures: [
                  Lure(1.2, 5.0, color: color),
                  freeFishing.lures[2],
                ],
                pieceColors: const [0],
              ),
            ),
            Toy.coins => (
              (1.8, 5.8 - 1.62),
              (1.8, 5.8 - bankDepth - TankTokens.badgeDrop),
              (4.2, 6.2 - 1.62),
              TankConfig.coins(
                banks: [
                  Bank(1.8, 5.8, color: color),
                  const Bank(4.2, 6.2),
                ],
                pieceColors: const [0],
              ),
            ),
          };
          final game = TankGame(config, skin: Skin.sunny)
            ..onGameResize(Vector2(360, 592));
          addTearDown(() => game.sim.dispose());
          if (pictured) {
            game.art = switch (toy) {
              Toy.rings => rings,
              Toy.hoops => hoops,
              Toy.fishing => fishing,
              Toy.coins => coins,
            };
          }
          final reason = 'colour ${color + 1}';
          final own = AppColors.pieces[color];
          if (pictured && (toy == Toy.fishing || toy == Toy.coins)) {
            // These pictures are shaded, so no pixel has the very colour.
            expect(await nearest(game, x, y), own, reason: reason);
            expect(
              await nearest(game, plainX, plainY),
              AppColors.target,
              reason: reason,
            );
          } else {
            final target = await look(game, x, y, 0.06);
            expect(target(own), isNotEmpty, reason: reason);
            expect(target(AppColors.target), isEmpty, reason: reason);
            final plain = await look(game, plainX, plainY, 0.06);
            expect(plain(AppColors.target), isNotEmpty, reason: reason);
            expect(plain(own), isEmpty, reason: reason);
          }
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
          final under = await look(
            game,
            plainX,
            plainY - y + badgeY,
            2 * ballR,
          );
          expect(under(AppColors.pieceOutline), isEmpty, reason: reason);
          expect(under(AppColors.target), isEmpty, reason: reason);
        }
      },
    );
  }
}
