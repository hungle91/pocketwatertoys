// Makes the images and app icons from the originals in art/. macOS only (sips).
//
//   flutter test tool/make_images.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/theme/stickers.dart';
import 'package:pocketwatertoys/theme/tokens.dart';
import 'package:pocketwatertoys/theme/toy_art.dart';

const _icon = 'art/icon-ring.png';
const _ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
const _res = 'android/app/src/main/res';

/// Pixels per dp of each Android density.
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

void main() {
  test('make images', () async {
    final temp = Directory.systemTemp.createTempSync('images');
    addTearDown(() => temp.deleteSync(recursive: true));
    Directory('assets/images').createSync(recursive: true);

    _jpeg('art/wall.png', 'assets/images/wall.jpg', height: 1600);

    // 1260 px is the width of the tank on the largest phones.
    for (final name in [
      'sea',
      'reef',
      'pond',
      'sunset',
      'jellyfish',
      'castle',
    ]) {
      final to = 'assets/images/tank_$name.jpg';
      _jpeg('art/tank-$name.png', to, height: 1890);
    }

    // A sticker is 90 to 110 dp wide in the album of a phone.
    Directory('assets/images/stickers').createSync();
    for (final sticker in Sticker.values) {
      _resize('art/stickers/${sticker.name}.png', sticker.asset, 270);
    }

    // The board's two ends do not match, so it repeats mirrored. 84 px is the
    // 28 dp board on a 3x screen.
    final board = '${temp.path}/board.png';
    _sips(['--resampleHeight', '84', 'art/shelf-board.png', '--out', board]);
    final half = await _load(board);
    final pair = '${temp.path}/pair.png';
    await _paint(
      pair,
      half.width * 2,
      half.height,
      ImageShader(half, TileMode.mirror, TileMode.clamp, _move(0, 0)),
    );
    _jpeg(pair, 'assets/images/shelf_board.jpg');

    // The floor is at the bottom of its original, which is 2048 x 512.
    await _drawArt(floorArt, floorArtSize, const [
      ('art/tank-floor.png', Rect.fromLTWH(0, -168, 1260, 315), null),
    ]);

    await _drawArt(ringsArt, ringsArtSize, const [
      ('art/peg.png', pegInArt, 235),
      ('art/ring.png', ringInArt, 227),
    ]);
    final narrowNet = '${temp.path}/narrow-net.png';
    await _narrowNet('art/hoop-net.png', narrowNet);
    await _drawArt(hoopsArt, hoopsArtSize, [
      ('art/hoop-net.png', netInArt, null),
      (narrowNet, narrowNetInArt, null),
      ('art/hoop-rim.png', rimInArt, 232),
      ('art/ball.png', ballInArt, 223),
      ('art/hoop-base.png', netBaseInArt, null),
    ]);
    await _drawArt(coinArt, coinArtSize, const [
      ('art/coin-bank.png', bankInArt, null),
      ('art/coin.png', coinInArt, 231),
    ]);
    await _drawArt(fishingArt, fishingArtSize, const [
      ('art/fish.png', fishInArt, 205),
      ('art/fish-hook.png', hookInArt, null),
    ]);

    final contents =
        jsonDecode(File('$_ios/Contents.json').readAsStringSync()) as Map;
    for (final entry in contents['images'] as List) {
      final points = double.parse((entry['size'] as String).split('x').first);
      final scale = int.parse((entry['scale'] as String)[0]);
      _resize(_icon, '$_ios/${entry['filename']}', (points * scale).round());
    }

    // The adaptive icon shows the middle 72 of its 108 dp. The art fills that,
    // and its edge pixels are stretched over the rest. The base's rounded
    // corners are cut off first, or their outline would be stretched too.
    const inset = 60;
    final art = await _load(_icon);
    final cut = '${temp.path}/cut.png';
    await _paint(
      cut,
      art.width - 2 * inset,
      art.height,
      ImageShader(art, TileMode.clamp, TileMode.clamp, _move(-inset, 0)),
    );
    final margin = art.width ~/ 4;
    final foreground = '${temp.path}/foreground.png';
    await _paint(
      foreground,
      art.width + 2 * margin,
      art.height + 2 * margin,
      ImageShader(
        await _load(cut),
        TileMode.clamp,
        TileMode.clamp,
        _move(margin + inset, margin),
      ),
    );

    for (final MapEntry(key: name, value: density) in _densities.entries) {
      final folder = '$_res/mipmap-$name';
      _resize(_icon, '$folder/ic_launcher.png', (48 * density).round());
      _resize(
        foreground,
        '$folder/ic_launcher_foreground.png',
        (108 * density).round(),
      );
    }
  });
}

/// Pulls the net in at the top for the narrow rim: at the bottom it is as wide
/// as ever.
Future<void> _narrowNet(String from, String to) async {
  final net = await _load(from);
  final width = net.width.toDouble(), height = net.height.toDouble();
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  for (var y = 0.0; y < height; y++) {
    final down = math.min(1, y / height * TankTokens.netHeight / netDepth);
    double half(double rim) => rim + (netBottomHalf - rim) * down;
    canvas.drawImageRect(
      net,
      Rect.fromLTWH(0, y, width, 1),
      Rect.fromCenter(
        center: Offset(width / 2, y + 0.5),
        width: width * half(narrowHoopHalf) / half(hoopHalf),
        height: 1,
      ),
      Paint()
        ..filterQuality = FilterQuality.low
        ..isAntiAlias = false,
    );
  }
  final narrow = await recorder.endRecording().toImage(net.width, net.height);
  final png = await narrow.toByteData(format: ImageByteFormat.png);
  File(to).writeAsBytesSync(png!.buffer.asUint8List());
}

/// Puts pictures together in one. A piece has the [grey] of its body, which
/// becomes white, so that it takes the whole colour of the piece.
Future<void> _drawArt(
  String asset,
  Size size,
  List<(String from, Rect to, int? grey)> parts,
) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  for (final (from, to, grey) in parts) {
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (grey != null) {
      final gain = 255 / grey;
      final row = [0.2126 * gain, 0.7152 * gain, 0.0722 * gain, 0.0, 0.0];
      paint.colorFilter = ColorFilter.matrix([
        ...row, ...row, ...row, //
        0, 0, 0, 1, 0,
      ]);
    }
    final image = await _load(from);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      to,
      paint,
    );
  }
  final art = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final png = await art.toByteData(format: ImageByteFormat.png);
  File(asset).writeAsBytesSync(png!.buffer.asUint8List());
}

void _sips(List<String> arguments) {
  final result = Process.runSync('sips', arguments);
  expect(result.exitCode, 0, reason: '${result.stderr}');
}

void _resize(String from, String to, int size) =>
    _sips(['-z', '$size', '$size', from, '--out', to]);

void _jpeg(String from, String to, {int? height}) => _sips([
  '-s', 'format', 'jpeg', '-s', 'formatOptions', '85', //
  if (height != null) ...['--resampleHeight', '$height'],
  from, '--out', to,
]);

Future<Image> _load(String path) async {
  final codec = await instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

Float64List _move(int x, int y) => Float64List.fromList([
  1, 0, 0, 0, //
  0, 1, 0, 0,
  0, 0, 1, 0,
  x.toDouble(), y.toDouble(), 0, 1,
]);

Future<void> _paint(String path, int width, int height, Shader shader) async {
  final recorder = PictureRecorder();
  Canvas(recorder).drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..shader = shader,
  );
  final image = await recorder.endRecording().toImage(width, height);
  final png = await image.toByteData(format: ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}
