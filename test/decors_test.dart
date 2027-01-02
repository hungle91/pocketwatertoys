import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/app/decors.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:pocketwatertoys/theme/decors.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late Store store;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
  });

  int left(Decor decor, int day) => decorMilestones[decor]!.left(store, day);

  test('only the plain one is open at first, with Pro too', () {
    store.pro = true;
    expect(Decor.values.where((d) => isDecorOpen(d, store)), [Decor.plain]);
  });

  test('the dots open with the 25th finished round', () {
    store.progress = store.progress.copyWith(roundsDone: 24);
    expect(isDecorOpen(Decor.dots, store), isFalse);
    expect(left(Decor.dots, 20270110), 1);
    store.progress = store.progress.copyWith(roundsDone: 25);
    expect(isDecorOpen(Decor.dots, store), isTrue);
  });

  test('the stars open with 32 stars over all challenges', () {
    final stars = {
      for (var i = 1; i <= 8; i++) 'rings.$i': 3,
      'hoops.1': 3,
      'hoops.2': 3,
      'hoops.3': 1,
    };
    store.progress = store.progress.copyWith(stars: stars);
    expect(isDecorOpen(Decor.stars, store), isFalse);
    expect(left(Decor.stars, 20270110), 1);
    store.progress = store.progress.copyWith(stars: {...stars, 'hoops.3': 2});
    expect(isDecorOpen(Decor.stars, store), isTrue);
  });

  test('the candy opens with a streak of 10 days, and stays open', () {
    void finish(int day) => store.daily = store.daily.finish('rings', day);
    for (var day = 20270101; day <= 20270109; day++) {
      finish(day);
    }
    expect(isDecorOpen(Decor.candy, store), isFalse);
    expect(left(Decor.candy, 20270109), 1);
    finish(20270110);
    expect(isDecorOpen(Decor.candy, store), isTrue);
    finish(20270301);
    expect(isDecorOpen(Decor.candy, store), isTrue);
  });

  test('the waves open with the 250th finished round', () {
    store.progress = store.progress.copyWith(roundsDone: 249);
    expect(isDecorOpen(Decor.waves, store), isFalse);
    expect(left(Decor.waves, 20270110), 1);
    store.progress = store.progress.copyWith(roundsDone: 250);
    expect(isDecorOpen(Decor.waves, store), isTrue);
  });

  test('the crown opens with a streak of 30 days', () {
    void finish(int day) => store.daily = store.daily.finish('hoops', day);
    for (var day = 20270101; day <= 20270129; day++) {
      finish(day);
    }
    expect(isDecorOpen(Decor.crown, store), isFalse);
    expect(left(Decor.crown, 20270129), 1);
    finish(20270130);
    expect(isDecorOpen(Decor.crown, store), isTrue);
  });

  test('each toy keeps the one picked for it', () {
    store.progress = store.progress.copyWith(roundsDone: 25);
    expect(decorOf(Toy.rings, store), Decor.plain);
    pickDecor(store, Toy.rings, Decor.dots);
    expect(decorOf(Toy.rings, store), Decor.dots);
    expect(decorOf(Toy.hoops, store), Decor.plain);
  });

  test('one that is locked or unknown gives the plain one', () {
    pickDecor(store, Toy.rings, Decor.dots);
    expect(decorOf(Toy.rings, store), Decor.plain);
    store.settings = store.settings.copyWith(decors: {'hoops': 'plaid'});
    expect(decorOf(Toy.hoops, store), Decor.plain);
  });

  test('names are storage keys, so renaming one loses saved data', () {
    expect(Decor.values.map((d) => d.name), [
      'plain',
      'dots',
      'stars',
      'candy',
      'waves',
      'crown',
    ]);
  });
}
