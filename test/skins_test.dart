import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/app/skins.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final now = DateTime.utc(2026, 12, 25, 8);

void main() {
  late Store store;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
  });

  test('each toy starts in its own skin and keeps the one picked for it', () {
    expect(skinOf(Toy.rings, store, now), Skin.sunny);
    expect(skinOf(Toy.hoops, store, now), Skin.bubblegum);
    expect(skinOf(Toy.fishing, store, now), Skin.sunny);
    expect(skinOf(Toy.coins, store, now), Skin.bubblegum);

    pickSkin(store, Toy.rings, Skin.bubblegum);
    expect(skinOf(Toy.rings, store, now), Skin.bubblegum);
    expect(skinOf(Toy.hoops, store, now), Skin.bubblegum);
  });

  test('mint opens with the tenth finished round', () {
    store.progress = store.progress.copyWith(roundsDone: 9);
    expect(canWear(Skin.mint, store, now), isFalse);
    // Pro does not open it.
    store.pro = true;
    expect(canWear(Skin.mint, store, now), isFalse);
    store.pro = false;
    store.progress = store.progress.copyWith(roundsDone: 10);
    expect(canWear(Skin.mint, store, now), isTrue);
  });

  test('sky opens with the 50th finished round', () {
    store.progress = store.progress.copyWith(roundsDone: 49);
    // Pro does not open it.
    store.pro = true;
    expect(canWear(Skin.sky, store, now), isFalse);
    expect(skinMilestones[Skin.sky]!.left(store, 20270110), 1);
    store.pro = false;
    store.progress = store.progress.copyWith(roundsDone: 50);
    expect(canWear(Skin.sky, store, now), isTrue);
  });

  test('there are three Pro skins', () {
    // The product spec asks for at least three in 1.0.
    expect(Skin.values.where((s) => s.isPro), [
      Skin.grape,
      Skin.lime,
      Skin.tangerine,
    ]);
  });

  test('Pro opens the Pro skins, and losing it brings back the one before', () {
    expect(canWear(Skin.grape, store, now), isFalse);

    pickSkin(store, Toy.rings, Skin.bubblegum);
    store.pro = true;
    expect(canWear(Skin.grape, store, now), isTrue);
    pickSkin(store, Toy.rings, Skin.grape);
    expect(skinOf(Toy.rings, store, now), Skin.grape);

    store.pro = false;
    expect(skinOf(Toy.rings, store, now), Skin.bubblegum);

    // The pick is kept, so the skin is back with Pro.
    store.pro = true;
    expect(skinOf(Toy.rings, store, now), Skin.grape);
  });

  test('a borrowed skin is worn for 24 hours, then the one before it', () {
    store.progress = store.progress.copyWith(roundsDone: 10);
    pickSkin(store, Toy.rings, Skin.mint);
    expect(canWear(Skin.grape, store, now), isFalse);

    borrowSkin(store, Toy.rings, Skin.grape, now);
    final last = now.add(const Duration(hours: 23, minutes: 59));
    expect(skinOf(Toy.rings, store, now), Skin.grape);
    expect(skinOf(Toy.rings, store, last), Skin.grape);

    final over = now.add(const Duration(hours: 24));
    expect(canWear(Skin.grape, store, over), isFalse);
    expect(skinOf(Toy.rings, store, over), Skin.mint);
  });

  test('a borrowed skin tells the hours it has left, rounded up', () {
    int? left(Duration after, {bool pro = false}) =>
        loanHoursLeft(Skin.grape, store.progress, now.add(after), pro: pro);
    expect(left(Duration.zero), isNull);

    borrowSkin(store, Toy.rings, Skin.grape, now);
    expect(left(Duration.zero), 24);
    expect(left(const Duration(seconds: 1)), 24);
    expect(left(const Duration(hours: 1)), 23);
    expect(left(const Duration(hours: 23, minutes: 59, seconds: 59)), 1);
    expect(left(const Duration(hours: 24)), isNull);
    expect(loanHoursLeft(Skin.mint, store.progress, now, pro: false), isNull);
    // With Pro the skin is not worn on loan.
    expect(left(Duration.zero, pro: true), isNull);
  });

  test('the other toy can wear a borrowed skin, but only when told to', () {
    borrowSkin(store, Toy.rings, Skin.grape, now);
    expect(skinOf(Toy.hoops, store, now), Skin.bubblegum);
    pickSkin(store, Toy.hoops, Skin.grape);
    expect(skinOf(Toy.hoops, store, now), Skin.grape);

    // It wore the last loan until the end. The next one is not for it.
    final later = now.add(const Duration(days: 3));
    expect(skinOf(Toy.hoops, store, later), Skin.bubblegum);
    borrowSkin(store, Toy.rings, Skin.grape, later);
    expect(skinOf(Toy.rings, store, later), Skin.grape);
    expect(skinOf(Toy.hoops, store, later), Skin.bubblegum);
  });

  test('a stored name that is no skin gives the skin of the toy', () {
    store.settings = store.settings.copyWith(
      skins: {'hoops': 'plaid'},
      freeSkins: {'hoops': 'tartan'},
    );
    expect(skinOf(Toy.hoops, store, now), Skin.bubblegum);
  });

  test('skin names are storage keys, so renaming one loses saved data', () {
    expect(Skin.values.map((skin) => skin.name), [
      'sunny',
      'bubblegum',
      'mint',
      'sky',
      'grape',
      'lime',
      'tangerine',
    ]);
  });
}
