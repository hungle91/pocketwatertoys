import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/app/backdrops.dart';
import 'package:pocketwatertoys/app/daily.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:pocketwatertoys/theme/backdrops.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late Store store;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
  });

  void finishDays(Iterable<int> days, {Toy toy = Toy.rings}) {
    for (final day in days) {
      store.daily = store.daily.finish(toy.name, day);
    }
  }

  test('only the water is open at first, with Pro too', () {
    store.pro = true;
    expect(Backdrop.values.where((b) => isBackdropOpen(b, store)), [
      Backdrop.water,
    ]);
  });

  test('the reef opens with the third finished round', () {
    store.progress = store.progress.copyWith(roundsDone: 2);
    expect(isBackdropOpen(Backdrop.reef, store), isFalse);
    expect(backdropMilestones[Backdrop.reef]!.left(store, 20270110), 1);
    store.progress = store.progress.copyWith(roundsDone: 3);
    expect(isBackdropOpen(Backdrop.reef, store), isTrue);
  });

  test('the pond opens with 16 stars over all challenges', () {
    final stars = {for (var i = 1; i <= 4; i++) 'rings.$i': 3, 'hoops.1': 3};
    store.progress = store.progress.copyWith(stars: stars);
    expect(isBackdropOpen(Backdrop.pond, store), isFalse);
    expect(backdropMilestones[Backdrop.pond]!.left(store, 20270110), 1);

    // Stars of a challenge that is not in the list do not count.
    store.progress = store.progress.copyWith(stars: {...stars, 'gone.1': 3});
    expect(isBackdropOpen(Backdrop.pond, store), isFalse);

    store.progress = store.progress.copyWith(stars: {...stars, 'hoops.2': 1});
    expect(isBackdropOpen(Backdrop.pond, store), isTrue);
  });

  test('the sunset opens with a streak of 5 days, and stays open', () {
    finishDays([20270130, 20270131, 20270201]);
    finishDays([20270202], toy: Toy.hoops);
    expect(isBackdropOpen(Backdrop.sunset, store), isFalse);
    expect(backdropMilestones[Backdrop.sunset]!.left(store, 20270202), 1);
    // The streak is over, so all five days are ahead again.
    expect(backdropMilestones[Backdrop.sunset]!.left(store, 20270210), 5);

    finishDays([20270203]);
    expect(isBackdropOpen(Backdrop.sunset, store), isTrue);
    finishDays([20270301]);
    expect(isBackdropOpen(Backdrop.sunset, store), isTrue);
  });

  test('the jellyfish open with a streak of 20 days', () {
    finishDays([for (var day = 1; day < 20; day++) 20270100 + day]);
    expect(isBackdropOpen(Backdrop.jellyfish, store), isFalse);
    expect(backdropMilestones[Backdrop.jellyfish]!.left(store, 20270119), 1);
    finishDays([20270120]);
    expect(isBackdropOpen(Backdrop.jellyfish, store), isTrue);
  });

  test('the sandcastle opens with the 100th finished round', () {
    store.progress = store.progress.copyWith(roundsDone: 99);
    expect(isBackdropOpen(Backdrop.castle, store), isFalse);
    expect(backdropMilestones[Backdrop.castle]!.left(store, 20270110), 1);
    store.progress = store.progress.copyWith(roundsDone: 100);
    expect(isBackdropOpen(Backdrop.castle, store), isTrue);
  });

  test('the longest streak is found among others, over both toys', () {
    expect(longestStreak({}), 0);
    expect(
      longestStreak({
        'rings': {20270110, 20270101, 20270102},
        'hoops': {20261231, 20270105, 20270106},
      }),
      3,
    );
  });

  test('each toy keeps the backdrop picked for it', () {
    store.progress = store.progress.copyWith(roundsDone: 3);
    expect(backdropOf(Toy.rings, store), Backdrop.water);
    pickBackdrop(store, Toy.rings, Backdrop.reef);
    expect(backdropOf(Toy.rings, store), Backdrop.reef);
    expect(backdropOf(Toy.hoops, store), Backdrop.water);
  });

  test('a backdrop that is locked or unknown gives the water', () {
    pickBackdrop(store, Toy.rings, Backdrop.reef);
    expect(backdropOf(Toy.rings, store), Backdrop.water);
    store.settings = store.settings.copyWith(backdrops: {'hoops': 'moon'});
    expect(backdropOf(Toy.hoops, store), Backdrop.water);
  });

  test('backdrop names are storage keys, so renaming one loses saved data', () {
    expect(Backdrop.values.map((b) => b.name), [
      'water',
      'reef',
      'pond',
      'sunset',
      'jellyfish',
      'castle',
    ]);
  });
}
