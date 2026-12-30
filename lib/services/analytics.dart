import 'dart:async';

import 'package:flutter/foundation.dart';

import 'store.dart';

/// Where the Pro page was opened from.
enum ProSource { skin, settings, shelf, lab, archive }

/// The statistics SDK of the phone. A call that throws has failed.
abstract interface class AnalyticsSdk {
  /// Records whether the player consents to statistics. The consents to do with
  /// ads are always refused.
  Future<void> setConsent(bool statistics);

  /// Kept by the SDK from one launch to the next. While off, events are dropped.
  Future<void> setEnabled(bool enabled);

  /// Erases what is stored on the phone and changes the random ID.
  Future<void> reset();

  Future<void> logEvent(String name, Map<String, Object> parameters);
}

/// Every statistics rule of the app (docs/system-design.md, section 7). A
/// failure only costs the statistics.
class Analytics {
  /// Without [collect], as in a debug build, nothing is sent at all.
  Analytics(this._store, this._sdk, {required this._collect})
    : _switchedOn = _store.settings.statistics {
    _apply();
    _store.addListener(_onStore);
  }

  final Store _store;
  final AnalyticsSdk _sdk;
  final bool _collect;

  /// The usage statistics switch of the settings.
  bool _switchedOn;

  /// What UMP said in this launch. Until then the SDK goes by what it
  /// remembers from the launch before.
  bool? _allowed;

  Future<void> _last = Future.value();

  /// UMP has answered, or has changed its answer.
  void consent(bool allowed) {
    _allowed = allowed;
    _apply();
  }

  /// [challenge] is the id of the challenge that the round is on.
  void roundStarted(String toy, String mode, {String? challenge}) =>
      _log('round_start', {'toy': toy, 'mode': mode, 'challenge': ?challenge});

  void roundDone(
    String toy,
    String mode, {
    required double seconds,
    required int pumps,
    String? challenge,
    int? stars,
  }) => _log('round_done', {
    'toy': toy,
    'mode': mode,
    'seconds': seconds,
    'pumps': pumps,
    'challenge': ?challenge,
    'stars': ?stars,
  });

  /// Once for each toy and day.
  void dailyDone(String toy, {required int streak}) =>
      _log('daily_done', {'toy': toy, 'streak': streak});

  void proViewed(ProSource source) => _log('pro_view', {'source': source.name});

  void proPurchased(ProSource source) =>
      _log('pro_purchase', {'source': source.name});

  /// [type] is `interstitial` or `rewarded`.
  void adShown(String type) => _log('ad_shown', {'type': type});

  /// The player asked for the share sheet. What they did with it is not known.
  void shared(String toy, String mode) =>
      _log('share', {'toy': toy, 'mode': mode});

  void _onStore() {
    final on = _store.settings.statistics;
    if (on == _switchedOn) return;
    _switchedOn = on;
    _apply();
    if (!on) _queue('the reset', _sdk.reset);
  }

  void _apply() {
    final allowed = _allowed;
    // Also while off: it takes back what UMP has granted to do with ads.
    if (allowed != null) {
      _queue('the consent', () => _sdk.setConsent(allowed));
    }
    final enabled = _collect && _switchedOn ? allowed : false;
    if (enabled != null) {
      _queue('switching', () => _sdk.setEnabled(enabled));
    }
  }

  void _log(String name, Map<String, Object> parameters) =>
      _queue('the event $name', () => _sdk.logEvent(name, parameters));

  /// One call after the other, so that a switch never overtakes an event.
  void _queue(String what, Future<void> Function() call) {
    _last = _last
        .then((_) => call())
        .catchError((Object e) => debugPrint('Analytics: $what failed: $e'));
  }
}
