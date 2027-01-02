import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/app/album.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:pocketwatertoys/theme/stickers.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late Store store;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
  });

  void finish(String toy, int day) =>
      store.daily = store.daily.finish(toy, day);

  test('each daily tank that was finished on its day gives the next sticker, '
      'whatever its toy', () {
    expect(stickersOf(store), isEmpty);
    finish('hoops', 20270110);
    expect(stickersOf(store), [Sticker.duck]);
    finish('rings', 20270110);
    // A day that was missed costs nothing.
    finish('rings', 20270301);
    expect(stickersOf(store), [Sticker.duck, Sticker.starfish, Sticker.shell]);
    // The same tank again gives none.
    finish('rings', 20270301);
    expect(stickersOf(store), hasLength(3));
  });

  test('a past tank gives none, and neither do rounds and stars', () {
    store
      ..daily = store.daily.withStars({Daily.keyOf('rings', 20270110): 3})
      ..progress = store.progress.copyWith(
        roundsDone: 9,
        stars: {'rings.1': 3},
      );
    expect(stickersOf(store), isEmpty);
  });

  test('the album is full with the 24th tank, and stays so', () {
    for (var day = 1; day <= 23; day++) {
      finish('rings', 20270100 + day);
    }
    expect(stickersOf(store), isNot(contains(Sticker.treasure)));
    finish('rings', 20270124);
    expect(stickersOf(store), Sticker.values);
    finish('rings', 20270125);
    expect(stickersOf(store), Sticker.values);
  });

  // From 1.0 on a change here would take a sticker away from somebody, or give
  // them another one. New ones go to the end.
  test('the stickers keep their order', () {
    expect(Sticker.values.map((sticker) => sticker.name), [
      ...['duck', 'starfish', 'shell', 'fish', 'crab', 'bucket'],
      ...['octopus', 'sailboat', 'seahorse', 'turtle', 'umbrella', 'jellyfish'],
      ...['lighthouse', 'whale', 'anchor', 'penguin', 'submarine', 'dolphin'],
      ...['popsicle', 'pufferfish', 'bottle', 'island', 'pearl', 'treasure'],
    ]);
  });

  test('each has a picture of its own with a clear corner', () async {
    final seen = <int>{};
    for (final sticker in Sticker.values) {
      final bytes = File(sticker.asset).readAsBytesSync();
      seen.add(Object.hashAll(bytes));
      final codec = await instantiateImageCodec(bytes);
      final image = (await codec.getNextFrame()).image;
      addTearDown(image.dispose);
      expect(image.width, image.height, reason: sticker.name);
      final pixels = (await image.toByteData())!;
      expect(pixels.getUint8(3), 0, reason: sticker.name);
    }
    expect(seen, hasLength(Sticker.values.length));
  });
}
