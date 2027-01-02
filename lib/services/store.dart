import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _version = 1;
const _settingsKey = 'settings';
const _progressKey = 'progress';
const _recordsKey = 'records';
const _roundsKey = 'rounds';
const _proKey = 'pro';
const _adsKey = 'ads';
const _dailyKey = 'daily';

/// Everything the app remembers between launches.
class Store extends ChangeNotifier {
  Store._(this._prefs, Map<String, Object?> saved) {
    _settings = _read(saved, _settingsKey, Settings._fromJson);
    _progress = _read(saved, _progressKey, Progress._fromJson);
    _records = _read(saved, _recordsKey, Records._fromJson);
    _rounds = _read(saved, _roundsKey, Rounds._fromJson);
    final pro = _read(
      saved,
      _proKey,
      (json) =>
          (json['owned'] as bool? ?? false, json['pendingSource'] as String?),
    );
    _pro = pro.$1;
    _proSource = pro.$2;
    _ads = _read(saved, _adsKey, AdCounts._fromJson);
    _daily = _read(saved, _dailyKey, Daily._fromJson);
  }

  static Future<Store> load() async {
    try {
      final prefs = SharedPreferencesAsync();
      return Store._(
        prefs,
        await prefs.getAll(
          allowList: {
            _settingsKey,
            _progressKey,
            _recordsKey,
            _roundsKey,
            _proKey,
            _adsKey,
            _dailyKey,
          },
        ),
      );
    } catch (e) {
      debugPrint('Store: cannot read, nothing is saved this launch: $e');
      return Store._(null, const {});
    }
  }

  /// Null when reading failed: saving then could overwrite good data.
  final SharedPreferencesAsync? _prefs;

  Future<void> _lastWrite = Future.value();

  late Settings _settings;
  Settings get settings => _settings;
  set settings(Settings value) {
    _settings = value;
    _write(_settingsKey, value._toJson());
    notifyListeners();
  }

  late Progress _progress;
  Progress get progress => _progress;
  set progress(Progress value) {
    _progress = value;
    _write(_progressKey, value._toJson());
    notifyListeners();
  }

  late Records _records;
  Records get records => _records;
  set records(Records value) {
    _records = value;
    _write(_recordsKey, value._toJson());
    notifyListeners();
  }

  late Rounds _rounds;
  Rounds get rounds => _rounds;
  set rounds(Rounds value) {
    _rounds = value;
    _write(_roundsKey, value._toJson());
    notifyListeners();
  }

  late Daily _daily;
  Daily get daily => _daily;
  set daily(Daily value) {
    _daily = value;
    _write(_dailyKey, value._toJson());
    notifyListeners();
  }

  /// What the store last said about Pro. It can come from a backup of another
  /// store account, so only `Purchases` writes it, after asking the store.
  late bool _pro;
  bool get pro => _pro;
  set pro(bool value) {
    _pro = value;
    _writePro();
    notifyListeners();
  }

  /// Where a purchase that waits for approval was started from, to report it
  /// once it goes through. Only `Purchases` uses it.
  late String? _proSource;
  String? get proSource => _proSource;
  set proSource(String? value) {
    _proSource = value;
    _writePro();
    notifyListeners();
  }

  void _writePro() =>
      _write(_proKey, {'owned': _pro, 'pendingSource': _proSource});

  /// Only `Ads` writes it.
  late AdCounts _ads;
  AdCounts get ads => _ads;
  set ads(AdCounts value) {
    _ads = value;
    _write(_adsKey, value._toJson());
    notifyListeners();
  }

  T _read<T>(
    Map<String, Object?> saved,
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final text = saved[key];
    if (text == null) return fromJson(const {});
    try {
      final json = jsonDecode(text as String) as Map<String, dynamic>;
      if (json['v'] != _version) throw FormatException('v is ${json['v']}');
      return fromJson(json);
    } catch (e) {
      debugPrint('Store: "$key" is damaged and was reset: $e');
      _write(key, const {});
      return fromJson(const {});
    }
  }

  void _write(String key, Map<String, Object?> json) {
    final prefs = _prefs;
    if (prefs == null) return;
    final text = jsonEncode({'v': _version, ...json});
    _lastWrite = _lastWrite
        .then((_) => prefs.setString(key, text))
        .catchError((Object e) => debugPrint('Store: cannot save "$key": $e'));
  }
}

/// What is set in Tank Lab: the name of the water, and how many pieces and
/// targets.
typedef SavedLab = ({String water, int pieces, int targets});

class Settings {
  Settings._({
    required this.sound,
    required this.haptics,
    required this.reduceMotion,
    required this.statistics,
    required Map<String, String> skins,
    required Map<String, String> freeSkins,
    required Map<String, String> backdrops,
    required Map<String, String> decors,
    required Map<String, SavedLab> lab,
  }) : skins = Map.unmodifiable(skins),
       freeSkins = Map.unmodifiable(freeSkins),
       backdrops = Map.unmodifiable(backdrops),
       decors = Map.unmodifiable(decors),
       lab = Map.unmodifiable(lab);

  Settings._fromJson(Map<String, dynamic> json)
    : this._(
        sound: json['sound'] as bool? ?? true,
        haptics: json['haptics'] as bool? ?? true,
        reduceMotion: json['reduceMotion'] as bool? ?? false,
        statistics: json['statistics'] as bool? ?? true,
        skins: Map.from(json['skins'] as Map? ?? const {}),
        freeSkins: Map.from(json['freeSkins'] as Map? ?? const {}),
        backdrops: Map.from(json['backdrops'] as Map? ?? const {}),
        decors: Map.from(json['decors'] as Map? ?? const {}),
        lab: {
          for (final MapEntry(:key, :value)
              in (json['lab'] as Map<String, dynamic>? ?? const {}).entries)
            // A damaged one is left out: it must not cost the other settings.
            if (value case {
              'water': final String water,
              'pieces': final int pieces,
              'targets': final int targets,
            })
              key: (water: water, pieces: pieces, targets: targets),
        },
      );

  final bool sound, haptics, reduceMotion;

  /// Usage statistics may be sent, where UMP allows it too.
  final bool statistics;

  /// Skin name by toy name. A toy without an entry uses its default skin.
  final Map<String, String> skins;

  /// The last pick by toy name that was not a Pro skin. It returns when the one
  /// in [skins] can no longer be used.
  final Map<String, String> freeSkins;

  /// Backdrop name by toy name. A toy without an entry has `water`.
  final Map<String, String> backdrops;

  /// Decor name by toy name. A toy without an entry is plain.
  final Map<String, String> decors;

  /// By toy name. A toy without an entry has the tank of free play.
  final Map<String, SavedLab> lab;

  Settings copyWith({
    bool? sound,
    bool? haptics,
    bool? reduceMotion,
    bool? statistics,
    Map<String, String>? skins,
    Map<String, String>? freeSkins,
    Map<String, String>? backdrops,
    Map<String, String>? decors,
    Map<String, SavedLab>? lab,
  }) => Settings._(
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    statistics: statistics ?? this.statistics,
    skins: skins ?? this.skins,
    freeSkins: freeSkins ?? this.freeSkins,
    backdrops: backdrops ?? this.backdrops,
    decors: decors ?? this.decors,
    lab: lab ?? this.lab,
  );

  Map<String, Object?> _toJson() => {
    'sound': sound,
    'haptics': haptics,
    'reduceMotion': reduceMotion,
    'statistics': statistics,
    'skins': skins,
    'freeSkins': freeSkins,
    'backdrops': backdrops,
    'decors': decors,
    'lab': {
      for (final MapEntry(:key, value: (:water, :pieces, :targets))
          in lab.entries)
        key: {'water': water, 'pieces': pieces, 'targets': targets},
    },
  };
}

/// A Pro skin on loan. It stays here after [until]; the reader compares it with
/// the clock.
typedef BorrowedSkin = ({String skin, DateTime until});

class Progress {
  Progress._({
    required this.tutorialSeen,
    required this.sessions,
    required this.roundsDone,
    required this.borrowed,
    required Map<String, int> stars,
  }) : stars = Map.unmodifiable(stars);

  Progress._fromJson(Map<String, dynamic> json)
    : this._(
        tutorialSeen: json['tutorialSeen'] as bool? ?? false,
        sessions: json['sessions'] as int? ?? 0,
        roundsDone: json['roundsDone'] as int? ?? 0,
        borrowed: switch (json['borrowed']) {
          null => null,
          final borrowed => (
            skin: borrowed['skin'] as String,
            until: DateTime.fromMillisecondsSinceEpoch(
              borrowed['until'] as int,
              isUtc: true,
            ),
          ),
        },
        stars: Map.from(json['stars'] as Map? ?? const {}),
      );

  final bool tutorialSeen;

  /// Rounds are counted over both toys.
  final int sessions, roundsDone;
  final BorrowedSkin? borrowed;

  /// The most stars earned on each challenge, by its id.
  final Map<String, int> stars;

  Progress copyWith({
    bool? tutorialSeen,
    int? sessions,
    int? roundsDone,
    BorrowedSkin? borrowed,
    Map<String, int>? stars,
  }) => Progress._(
    tutorialSeen: tutorialSeen ?? this.tutorialSeen,
    sessions: sessions ?? this.sessions,
    roundsDone: roundsDone ?? this.roundsDone,
    borrowed: borrowed ?? this.borrowed,
    stars: stars ?? this.stars,
  );

  Map<String, Object?> _toJson() => {
    'tutorialSeen': tutorialSeen,
    'sessions': sessions,
    'roundsDone': roundsDone,
    'borrowed': switch (borrowed) {
      null => null,
      final b => {'skin': b.skin, 'until': b.until.millisecondsSinceEpoch},
    },
    'stars': stars,
  };
}

/// Best time and best number of presses, kept apart because they can come from
/// different rounds. Keys are `<toy>.<mode>`, such as `rings.free`.
class Records {
  Records._({
    required Map<String, double> bestSeconds,
    required Map<String, int> bestPresses,
  }) : bestSeconds = Map.unmodifiable(bestSeconds),
       bestPresses = Map.unmodifiable(bestPresses);

  Records._fromJson(Map<String, dynamic> json)
    : this._(
        bestSeconds: {
          for (final MapEntry(:key, :value)
              in (json['bestSeconds'] as Map<String, dynamic>? ?? const {})
                  .entries)
            key: (value as num).toDouble(),
        },
        bestPresses: Map.from(json['bestPresses'] as Map? ?? const {}),
      );

  final Map<String, double> bestSeconds;
  final Map<String, int> bestPresses;

  Records copyWith({
    Map<String, double>? bestSeconds,
    Map<String, int>? bestPresses,
  }) => Records._(
    bestSeconds: bestSeconds ?? this.bestSeconds,
    bestPresses: bestPresses ?? this.bestPresses,
  );

  Map<String, Object?> _toJson() => {
    'bestSeconds': bestSeconds,
    'bestPresses': bestPresses,
  };
}

/// The unfinished rounds, as the game hands them over, and the round that was
/// on screen when the app last left the foreground. Keys are `<toy>.<mode>`,
/// such as `rings.free`, or `challenge.<id>`.
class Rounds {
  Rounds._({
    required this.playing,
    required Map<String, Map<String, dynamic>> unfinished,
  }) : unfinished = Map.unmodifiable(unfinished);

  Rounds._fromJson(Map<String, dynamic> json)
    : this._(
        playing: json['playing'] as String?,
        unfinished: Map.from(json['unfinished'] as Map? ?? const {}),
      );

  final String? playing;

  /// A key without an entry starts a new round.
  final Map<String, Map<String, dynamic>> unfinished;

  /// Stores [round] under [key], or forgets the round there when it is null.
  /// [playing] replaces the old value.
  Rounds put(String key, Map<String, dynamic>? round, {String? playing}) =>
      Rounds._(
        playing: playing,
        unfinished: {
          for (final e in unfinished.entries)
            if (e.key != key) e.key: e.value,
          key: ?round,
        },
      );

  Map<String, Object?> _toJson() => {
    'playing': playing,
    'unfinished': unfinished,
  };
}

/// The days whose daily tank was finished, and the stars earned on the tanks.
/// A day is `yyyymmdd`.
class Daily {
  Daily._({
    required Map<String, Set<int>> done,
    required Map<String, int> stars,
  }) : done = Map.unmodifiable(done),
       stars = Map.unmodifiable(stars);

  Daily._fromJson(Map<String, dynamic> json)
    : this._(
        done: {
          for (final MapEntry(:key, :value)
              in (json['done'] as Map<String, dynamic>? ?? const {}).entries)
            key: Set<int>.from(value as List),
        },
        stars: {
          for (final MapEntry(:key, :value)
              in (json['stars'] as Map<String, dynamic>? ?? const {}).entries)
            // A damaged one is left out: it must not cost the streak.
            if (value is int) key: value,
        },
      );

  /// By toy name, the days on which their own tank was finished.
  final Map<String, Set<int>> done;

  /// The most stars earned on each tank, by [keyOf]. Also on that of a day gone
  /// by, which does not make the day one of [done].
  final Map<String, int> stars;

  static String keyOf(String toy, int day) => '$toy.$day';

  bool has(String toy, int day) => done[toy]?.contains(day) ?? false;

  int starsOf(String toy, int day) => stars[keyOf(toy, day)] ?? 0;

  Daily finish(String toy, int day) => Daily._(
    done: {
      ...done,
      toy: {...?done[toy], day},
    },
    stars: stars,
  );

  Daily withStars(Map<String, int> stars) => Daily._(done: done, stars: stars);

  Map<String, Object?> _toJson() => {
    'done': {
      for (final MapEntry(:key, :value) in done.entries) key: [...value],
    },
    'stars': stars,
  };
}

/// What the ad rules count.
class AdCounts {
  AdCounts._({
    required this.lastFullScreen,
    required this.day,
    required this.interstitials,
    required this.loans,
  });

  AdCounts._fromJson(Map<String, dynamic> json)
    : this._(
        lastFullScreen: switch (json['lastFullScreen']) {
          null => null,
          final ms => DateTime.fromMillisecondsSinceEpoch(
            ms as int,
            isUtc: true,
          ),
        },
        day: json['day'] as int? ?? 0,
        interstitials: json['interstitials'] as int? ?? 0,
        loans: json['loans'] as int? ?? 0,
      );

  /// When an interstitial or a rewarded ad was last on screen.
  final DateTime? lastFullScreen;

  /// The day of the two counts as `yyyymmdd`, by the clock of the phone.
  final int day;

  /// Interstitials shown and loans earned on [day].
  final int interstitials, loans;

  /// These counts on [day]: another day starts from zero.
  AdCounts on(int day) => day == this.day
      ? this
      : AdCounts._(
          lastFullScreen: lastFullScreen,
          day: day,
          interstitials: 0,
          loans: 0,
        );

  AdCounts copyWith({
    DateTime? lastFullScreen,
    int? interstitials,
    int? loans,
  }) => AdCounts._(
    lastFullScreen: lastFullScreen ?? this.lastFullScreen,
    day: day,
    interstitials: interstitials ?? this.interstitials,
    loans: loans ?? this.loans,
  );

  Map<String, Object?> _toJson() => {
    'lastFullScreen': lastFullScreen?.millisecondsSinceEpoch,
    'day': day,
    'interstitials': interstitials,
    'loans': loans,
  };
}
