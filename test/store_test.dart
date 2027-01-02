import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

Future<Store> open([Map<String, Object> saved = const {}]) {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(saved);
  return Store.load();
}

Future<Store> reopen() async {
  await pumpEventQueue();
  return Store.load();
}

base class FaultyStorage extends InMemorySharedPreferencesAsync {
  FaultyStorage(super.data) : super.withData();

  bool failReads = false, failWrites = false;
  Duration writeDelay = Duration.zero;

  @override
  Future<Map<String, Object>> getPreferences(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async {
    if (failReads) throw PlatformException(code: 'read');
    return super.getPreferences(parameters, options);
  }

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (failWrites) throw PlatformException(code: 'write');
    await Future<void>.delayed(writeDelay);
    return super.setString(key, value, options);
  }
}

void main() {
  test('settings, progress and records survive a restart', () async {
    var store = await open();
    final until = DateTime.utc(2026, 12, 25, 8, 30);
    store.settings = store.settings.copyWith(
      sound: false,
      haptics: false,
      reduceMotion: true,
      statistics: false,
      skins: {'rings': 'grape'},
      freeSkins: {'rings': 'mint'},
      backdrops: {'rings': 'reef'},
      decors: {'rings': 'dots'},
      lab: {'rings': (water: 'thick', pieces: 6, targets: 3)},
    );
    store.progress = store.progress.copyWith(
      tutorialSeen: true,
      sessions: 3,
      roundsDone: 10,
      borrowed: (skin: 'grape', until: until),
      stars: {'rings.1': 3},
    );
    store.records = store.records.copyWith(
      bestSeconds: {'rings.free': 42},
      bestPresses: {'rings.free': 31, 'hoops.free': 18},
    );
    store.pro = true;
    store.proSource = 'shelf';

    store = await reopen();
    expect(store.settings.sound, isFalse);
    expect(store.settings.haptics, isFalse);
    expect(store.settings.reduceMotion, isTrue);
    expect(store.settings.statistics, isFalse);
    expect(store.proSource, 'shelf');
    expect(store.settings.skins, {'rings': 'grape'});
    expect(store.settings.freeSkins, {'rings': 'mint'});
    expect(store.settings.backdrops, {'rings': 'reef'});
    expect(store.settings.decors, {'rings': 'dots'});
    expect(store.settings.lab, {
      'rings': (water: 'thick', pieces: 6, targets: 3),
    });
    expect(store.progress.tutorialSeen, isTrue);
    expect(store.progress.sessions, 3);
    expect(store.progress.roundsDone, 10);
    expect(store.progress.borrowed, (skin: 'grape', until: until));
    expect(store.progress.stars, {'rings.1': 3});
    expect(store.records.bestSeconds, {'rings.free': 42.0});
    expect(store.records.bestPresses, {'rings.free': 31, 'hoops.free': 18});
    expect(store.pro, isTrue);

    store.pro = false;
    store = await reopen();
    expect(store.pro, isFalse);
  });

  test('a first launch gets the defaults', () async {
    final store = await open();
    expect(store.settings.sound, isTrue);
    expect(store.settings.haptics, isTrue);
    expect(store.settings.reduceMotion, isFalse);
    expect(store.settings.statistics, isTrue);
    expect(store.proSource, isNull);
    expect(store.settings.skins, isEmpty);
    expect(store.settings.freeSkins, isEmpty);
    expect(store.progress.tutorialSeen, isFalse);
    expect(store.progress.sessions, 0);
    expect(store.progress.roundsDone, 0);
    expect(store.progress.borrowed, isNull);
    expect(store.progress.stars, isEmpty);
    expect(store.records.bestSeconds, isEmpty);
    expect(store.records.bestPresses, isEmpty);
    expect(store.rounds.playing, isNull);
    expect(store.rounds.unfinished, isEmpty);
    expect(store.pro, isFalse);
    expect(store.ads.lastFullScreen, isNull);
    expect(store.ads.interstitials, 0);
    expect(store.ads.loans, 0);
  });

  test('the ad counts survive a restart, and another day starts from '
      'zero', () async {
    var store = await open();
    final shown = DateTime.utc(2026, 12, 26, 9);
    store.ads = store.ads
        .on(20261226)
        .copyWith(lastFullScreen: shown, interstitials: 2, loans: 1);

    store = await reopen();
    expect(store.ads.lastFullScreen, shown);
    expect(store.ads.day, 20261226);
    expect(store.ads.interstitials, 2);
    expect(store.ads.loans, 1);
    expect(store.ads.on(20261226), same(store.ads));

    final next = store.ads.on(20261227);
    expect(next.lastFullScreen, shown);
    expect(next.day, 20261227);
    expect(next.interstitials, 0);
    expect(next.loans, 0);
  });

  test('ad counts of the wrong type are reset, and the rest is kept', () async {
    final store = await open({
      'settings': '{"v":1,"sound":false}',
      'ads': '{"v":1,"day":20261226,"interstitials":"6","loans":3}',
    });
    expect(store.ads.day, 0);
    expect(store.ads.loans, 0);
    expect(store.settings.sound, isFalse);
  });

  test(
    'each toy keeps an unfinished round in each mode over a restart',
    () async {
      var store = await open();
      final rings = {
        'time': 12.5,
        'pieces': [
          {'x': 1.5, 'scored': true},
        ],
      };
      store.rounds = store.rounds.put(
        'rings.free',
        rings,
        playing: 'rings.free',
      );
      store.rounds = store.rounds.put('rings.daily', {
        'presses': 3,
      }, playing: 'rings.daily');

      store = await reopen();
      expect(store.rounds.playing, 'rings.daily');
      expect(store.rounds.unfinished, {
        'rings.free': rings,
        'rings.daily': {'presses': 3},
      });

      store.rounds = store.rounds.put('rings.daily', null);
      store = await reopen();
      expect(store.rounds.playing, isNull);
      expect(store.rounds.unfinished, {'rings.free': rings});
      expect(() => store.rounds.unfinished.clear(), throwsUnsupportedError);
    },
  );

  test('the finished days survive a restart, each once', () async {
    var store = await open();
    expect(store.daily.done, isEmpty);
    store.daily = store.daily.finish('rings', 20270109);
    store.daily = store.daily.finish('rings', 20270110);
    store.daily = store.daily.finish('hoops', 20270110);
    store.daily = store.daily.finish('hoops', 20270110);

    store = await reopen();
    expect(store.daily.done, {
      'rings': {20270109, 20270110},
      'hoops': {20270110},
    });
    expect(store.daily.has('rings', 20270109), isTrue);
    expect(store.daily.has('hoops', 20270109), isFalse);
  });

  test('the stars of a day survive a restart, also without the day being '
      'done', () async {
    var store = await open();
    expect(store.daily.starsOf('rings', 20270109), 0);
    store.daily = store.daily.finish('hoops', 20270110).withStars({
      Daily.keyOf('rings', 20270109): 3,
      Daily.keyOf('hoops', 20270110): 1,
    });

    store = await reopen();
    expect(store.daily.starsOf('rings', 20270109), 3);
    expect(store.daily.starsOf('hoops', 20270109), 0);
    expect(store.daily.starsOf('hoops', 20270110), 1);
    expect(store.daily.done, {
      'hoops': {20270110},
    });
    expect(() => store.daily.stars.clear(), throwsUnsupportedError);
  });

  test('days stored before there were stars are kept, and a damaged star '
      'costs no other', () async {
    final before = await open({'daily': '{"v":1,"done":{"rings":[20270109]}}'});
    expect(before.daily.has('rings', 20270109), isTrue);
    expect(before.daily.stars, isEmpty);

    final damaged = await open({
      'daily':
          '{"v":1,"done":{"rings":[20270109]},'
          '"stars":{"rings.20270109":"x","hoops.20270109":2}}',
    });
    expect(damaged.daily.has('rings', 20270109), isTrue);
    expect(damaged.daily.stars, {'hoops.20270109': 2});
  });

  test('finished days of the wrong type are reset, and the rest is '
      'kept', () async {
    final store = await open({
      'settings': '{"v":1,"sound":false}',
      'daily': '{"v":1,"done":{"rings":[20270109,"20270110"]}}',
    });
    expect(store.daily.done, isEmpty);
    expect(store.settings.sound, isFalse);
  });

  test('a round that is not an object resets the rounds', () async {
    final store = await open({
      'settings': '{"v":1,"sound":false}',
      'rounds': '{"v":1,"playing":"rings.free","unfinished":{"rings.free":7}}',
    });
    expect(store.rounds.playing, isNull);
    expect(store.rounds.unfinished, isEmpty);
    expect(store.settings.sound, isFalse);
  });

  test('a missing field gets its default and the others are kept', () async {
    final store = await open({'progress': '{"v":1,"roundsDone":7}'});
    expect(store.progress.roundsDone, 7);
    expect(store.progress.tutorialSeen, isFalse);
    expect(store.progress.stars, isEmpty);
  });

  for (final (name, broken) in <(String, Object)>[
    ('cut-off JSON', '{"v":1,"roundsDone":7'),
    ('JSON that is not an object', '[7]'),
    ('a value that is not text', 7),
    ('a field of the wrong type', '{"v":1,"roundsDone":7,"sessions":"3"}'),
    ('a loan without an end', '{"v":1,"roundsDone":7,"borrowed":{"skin":"a"}}'),
    ('a loan that is not an object', '{"v":1,"roundsDone":7,"borrowed":3}'),
    ('stars that are no numbers', '{"v":1,"roundsDone":7,"stars":{"a":"3"}}'),
    ('no version', '{"roundsDone":7}'),
    ('an unknown version', '{"v":2,"roundsDone":7}'),
  ]) {
    test('$name resets that key only', () async {
      var store = await open({
        'settings': '{"v":1,"sound":false}',
        'progress': broken,
        'records': '{"v":1,"bestPresses":{"rings.free":31}}',
      });
      void check() {
        expect(store.progress.roundsDone, 0);
        expect(store.settings.sound, isFalse);
        expect(store.records.bestPresses, {'rings.free': 31});
      }

      check();
      await pumpEventQueue();
      final saved = await SharedPreferencesAsync().getString('progress');
      expect(jsonDecode(saved!), {'v': 1});
      store = await reopen();
      check();
    });
  }

  for (final (name, broken) in [
    ('of the wrong type', '{"v":1,"owned":"yes"}'),
    ('of an unknown version', '{"v":2,"owned":true}'),
    ('that is not an object', 'true'),
  ]) {
    test('Pro $name is not Pro, and the rest is kept', () async {
      var store = await open({
        'settings': '{"v":1,"sound":false}',
        'pro': broken,
      });
      expect(store.pro, isFalse);
      expect(store.settings.sound, isFalse);
      store = await reopen();
      expect(store.pro, isFalse);
    });
  }

  // It would switch the statistics back on for a player who switched them off.
  test('a damaged tank of Tank Lab costs that tank only', () async {
    final store = await open({
      'settings':
          '{"v":1,"statistics":false,"lab":{'
          '"rings":{"water":"thin","pieces":5},'
          '"hoops":{"water":"thin","pieces":4,"targets":2},'
          '"other":7}}',
    });
    expect(store.settings.statistics, isFalse);
    expect(store.settings.lab, {
      'hoops': (water: 'thin', pieces: 4, targets: 2),
    });
  });

  test('wrong types inside settings and records reset them', () async {
    final store = await open({
      'settings': '{"v":1,"sound":false,"skins":{"rings":1}}',
      'records':
          '{"v":1,"bestPresses":{"rings.free":31},'
          '"bestSeconds":{"rings.free":"42"}}',
    });
    expect(store.settings.sound, isTrue);
    expect(store.records.bestPresses, isEmpty);
  });

  test('a failed read does not cost the player what was saved', () async {
    final storage = FaultyStorage({'progress': '{"v":1,"roundsDone":7}'})
      ..failReads = true;
    SharedPreferencesAsyncPlatform.instance = storage;
    var store = await Store.load();
    store.progress = store.progress.copyWith(roundsDone: 1);
    expect(store.progress.roundsDone, 1);

    storage.failReads = false;
    store = await reopen();
    expect(store.progress.roundsDone, 7);
  });

  test('a failed write keeps the value and does not stop later ones', () async {
    final storage = FaultyStorage({})..failWrites = true;
    SharedPreferencesAsyncPlatform.instance = storage;
    var store = await Store.load();
    store.settings = store.settings.copyWith(sound: false);
    await pumpEventQueue();
    expect(store.settings.sound, isFalse);

    storage.failWrites = false;
    store.progress = store.progress.copyWith(sessions: 1);
    store = await reopen();
    expect(store.progress.sessions, 1);
  });

  test('a slow earlier write does not replace a later one', () async {
    final storage = FaultyStorage({})
      ..writeDelay = const Duration(milliseconds: 20);
    SharedPreferencesAsyncPlatform.instance = storage;
    var store = await Store.load();
    store.progress = store.progress.copyWith(roundsDone: 1);
    await pumpEventQueue();
    storage.writeDelay = Duration.zero;
    store.progress = store.progress.copyWith(roundsDone: 2);
    await Future<void>.delayed(const Duration(milliseconds: 60));

    store = await reopen();
    expect(store.progress.roundsDone, 2);
  });

  test('collections cannot change without being assigned', () async {
    final store = await open();
    final skins = {'rings': 'mint'};
    final seconds = {'rings.free': 42.0};
    store.settings = store.settings.copyWith(skins: skins);
    store.records = store.records.copyWith(bestSeconds: seconds);
    skins.clear();
    seconds.clear();
    expect(store.settings.skins, {'rings': 'mint'});
    expect(store.records.bestSeconds, {'rings.free': 42.0});
    expect(() => store.records.bestPresses['a'] = 1, throwsUnsupportedError);
  });

  test('listeners hear about every part', () async {
    final store = await open();
    var heard = 0;
    store.addListener(() => heard++);
    store.settings = store.settings.copyWith(sound: false);
    store.progress = store.progress.copyWith(sessions: 1);
    store.records = store.records.copyWith(bestPresses: {'rings.free': 9});
    store.rounds = store.rounds.put('rings', {'presses': 1});
    store.pro = true;
    store.ads = store.ads.copyWith(loans: 1);
    expect(heard, 6);
  });

  test('toy names are storage keys, so renaming one loses saved data', () {
    expect(Toy.values.map((toy) => toy.name), [
      'rings',
      'hoops',
      'fishing',
      'coins',
    ]);
  });
}
