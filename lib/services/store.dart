import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _version = 1;
const _settingsKey = 'settings';
const _progressKey = 'progress';
const _recordsKey = 'records';

/// Everything the app remembers between launches.
class Store extends ChangeNotifier {
  Store._(this._prefs, Map<String, Object?> saved) {
    _settings = _read(saved, _settingsKey, Settings._fromJson);
    _progress = _read(saved, _progressKey, Progress._fromJson);
    _records = _read(saved, _recordsKey, Records._fromJson);
  }

  static Future<Store> load() async {
    try {
      final prefs = SharedPreferencesAsync();
      return Store._(
        prefs,
        await prefs.getAll(
          allowList: {_settingsKey, _progressKey, _recordsKey},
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

class Settings {
  Settings._({
    required this.sound,
    required this.haptics,
    required this.reduceMotion,
    required Map<String, String> skins,
  }) : skins = Map.unmodifiable(skins);

  Settings._fromJson(Map<String, dynamic> json)
    : this._(
        sound: json['sound'] as bool? ?? true,
        haptics: json['haptics'] as bool? ?? true,
        reduceMotion: json['reduceMotion'] as bool? ?? false,
        skins: Map.from(json['skins'] as Map? ?? const {}),
      );

  final bool sound, haptics, reduceMotion;

  /// Skin name by toy name. A toy without an entry uses its default skin.
  final Map<String, String> skins;

  Settings copyWith({
    bool? sound,
    bool? haptics,
    bool? reduceMotion,
    Map<String, String>? skins,
  }) => Settings._(
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    skins: skins ?? this.skins,
  );

  Map<String, Object?> _toJson() => {
    'sound': sound,
    'haptics': haptics,
    'reduceMotion': reduceMotion,
    'skins': skins,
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
    required Set<String> unlockedSkins,
    required this.borrowed,
  }) : unlockedSkins = Set.unmodifiable(unlockedSkins);

  Progress._fromJson(Map<String, dynamic> json)
    : this._(
        tutorialSeen: json['tutorialSeen'] as bool? ?? false,
        sessions: json['sessions'] as int? ?? 0,
        roundsDone: json['roundsDone'] as int? ?? 0,
        unlockedSkins: Set.from(json['unlockedSkins'] as List? ?? const []),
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
      );

  final bool tutorialSeen;

  /// Rounds are counted over both toys.
  final int sessions, roundsDone;
  final Set<String> unlockedSkins;
  final BorrowedSkin? borrowed;

  Progress copyWith({
    bool? tutorialSeen,
    int? sessions,
    int? roundsDone,
    Set<String>? unlockedSkins,
    BorrowedSkin? borrowed,
  }) => Progress._(
    tutorialSeen: tutorialSeen ?? this.tutorialSeen,
    sessions: sessions ?? this.sessions,
    roundsDone: roundsDone ?? this.roundsDone,
    unlockedSkins: unlockedSkins ?? this.unlockedSkins,
    borrowed: borrowed ?? this.borrowed,
  );

  Map<String, Object?> _toJson() => {
    'tutorialSeen': tutorialSeen,
    'sessions': sessions,
    'roundsDone': roundsDone,
    'unlockedSkins': unlockedSkins.toList(),
    'borrowed': switch (borrowed) {
      null => null,
      final b => {'skin': b.skin, 'until': b.until.millisecondsSinceEpoch},
    },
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
