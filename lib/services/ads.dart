import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Widget;

import '../theme/tokens.dart';
import 'analytics.dart';
import 'store.dart';

/// The session from which an interstitial may show.
const interstitialFromSession = 2;
const interstitialsPerDay = 6;
const loansPerDay = 3;

enum FullScreenAd { interstitial, rewarded }

/// How watching an ad for a loan went.
enum LoanResult {
  earned,

  /// The ad was closed before the loan was due.
  closed,

  /// There was no ad to show.
  unavailable,
}

/// Reads `UMP_consentModeValues`, which holds one digit for each purpose of
/// consent mode. The fourth is for statistics, and 1 is a yes.
bool consentsToStatistics(String? values) =>
    values != null && values.length >= 4 && values[3] == '1';

/// The ad SDK of the phone and its consent form (UMP). A call that throws has
/// failed.
abstract interface class AdSdk {
  /// Asks UMP what this phone has to consent to.
  Future<void> updateConsent();

  /// Shows the consent form when one is due. Completes when it is closed.
  Future<void> showConsentForm();

  /// Whether UMP lets the app ask for ads.
  Future<bool> canRequestAds();

  /// Whether the settings have to offer [showPrivacyOptions].
  Future<bool> privacyOptionsRequired();

  /// Completes when the form is closed.
  Future<void> showPrivacyOptions();

  /// Whether UMP asks for no consent, or has it for usage statistics.
  Future<bool> statisticsAllowed();

  /// Starts the SDK. None of the calls below is made before it.
  Future<void> start();

  Future<void> setMuted(bool muted);

  /// Loads the banner of the shelf in place of the one before.
  Future<Widget> loadBanner();

  void disposeBanner();

  /// Loads [ad] and keeps it for [show], in place of the one before.
  Future<void> load(FullScreenAd ad);

  /// Shows the loaded [ad] and completes when it is closed. [onShown] is
  /// called when it is on screen, [onEarned] when the reward of a rewarded ad
  /// is due.
  Future<void> show(
    FullScreenAd ad, {
    required VoidCallback onShown,
    VoidCallback? onEarned,
  });
}

/// Every ad rule of the app (docs/system-design.md, section 6.1). UMP and the
/// SDK start when the shelf first comes into view, and a failure only costs
/// the ads.
class Ads extends ChangeNotifier {
  Ads(
    this._store,
    this._sdk,
    this._analytics, {
    DateTime Function() clock = DateTime.now,
  }) : _clock = clock,
       _pro = _store.pro,
       _sessionStart = clock() {
    _store.addListener(_onStore);
  }

  final Store _store;
  final AdSdk _sdk;
  final Analytics _analytics;
  final DateTime Function() _clock;

  bool _pro;
  DateTime _sessionStart;

  /// The shelf is in view, and it has a slot for the banner.
  bool _shelf = false, _slot = false;

  /// UMP has answered in this launch.
  bool _consentAsked = false;
  Future<void>? _asking;
  bool _mayRequest = false;
  bool _started = false;
  Future<bool>? _starting;
  bool? _muted;

  /// Whether the settings have to offer [showPrivacyOptions].
  bool get privacyOptions => _privacyOptions;
  bool _privacyOptions = false;

  /// The banner of the shelf, once it is loaded.
  Widget? get banner => _banner;
  Widget? _banner;
  bool _bannerLoading = false;
  int _bannerLoads = 0;

  final _loadedAt = <FullScreenAd, DateTime>{};
  final _loading = <FullScreenAd, Future<bool>>{};

  AdCounts _counts(DateTime now) =>
      _store.ads.on(now.year * 10000 + now.month * 100 + now.day);

  void sessionStarted() {
    _sessionStart = _clock();
    if (_shelf) _fill();
  }

  /// The shelf has come into view, or a page has covered it. [slot] tells
  /// whether the shelf has room for a banner.
  void shelfInView(bool inView, {bool slot = true}) {
    _slot = slot;
    if (inView == _shelf) return;
    _shelf = inView;
    if (inView) {
      _refresh();
    } else {
      _dropBanner();
    }
  }

  /// UMP is asked once per launch. After a failure it is asked again when the
  /// shelf next comes into view.
  Future<void> _refresh() =>
      _consentAsked ? _fill() : (_asking ??= _askConsent());

  Future<void> _askConsent() async {
    final updated = _try('the consent update', _sdk.updateConsent);
    // What UMP learned at an earlier launch lets the ads start meanwhile.
    final early = _allow();
    final answered = await updated;
    if (answered && await _try('the consent form', _sdk.showConsentForm)) {
      _consentAsked = true;
    }
    // Right after UMP, before anything that can take long: UMP grants Firebase
    // what has to do with ads, and this takes it back. Without an answer the
    // statistics stay as the launch before left them.
    if (answered) await _tellAnalytics();
    await early;
    try {
      _privacyOptions = await _sdk.privacyOptionsRequired();
    } catch (e) {
      debugPrint('Ads: the privacy options are unknown: $e');
    }
    _asking = null;
    notifyListeners();
    await _allow();
  }

  Future<void> _tellAnalytics() async {
    var allowed = false;
    try {
      allowed = await _sdk.statisticsAllowed();
    } catch (e) {
      debugPrint('Ads: UMP did not say whether statistics are allowed: $e');
    }
    _analytics.consent(allowed);
  }

  Future<void> _allow() async {
    if (!_mayRequest) {
      try {
        _mayRequest = await _sdk.canRequestAds();
      } catch (e) {
        debugPrint('Ads: UMP did not say whether ads may be asked for: $e');
      }
    }
    await _fill();
  }

  /// Starts the SDK once, then loads what can be shown from here.
  Future<void> _fill() async {
    if (!_mayRequest || _store.pro) return;
    if (!_started) {
      final started = await (_starting ??= _try('the start', _sdk.start));
      _starting = null;
      if (!started) return;
      _started = true;
    }
    if (_store.pro) return;
    _mute();
    _loadBanner();
    if (_store.progress.sessions >= interstitialFromSession &&
        _counts(_clock()).interstitials < interstitialsPerDay &&
        !_has(FullScreenAd.interstitial)) {
      _load(FullScreenAd.interstitial);
    }
  }

  void _mute() {
    final muted = !_store.settings.sound;
    if (muted == _muted) return;
    _muted = muted;
    _try('muting', () => _sdk.setMuted(muted));
  }

  void _onStore() {
    if (_started) _mute();
    if (_store.pro == _pro) return;
    _pro = _store.pro;
    if (_pro) {
      _dropBanner();
    } else if (_shelf) {
      _fill();
    }
  }

  Future<void> _loadBanner() async {
    if (!_shelf || !_slot || _banner != null || _bannerLoading) return;
    _bannerLoading = true;
    final load = ++_bannerLoads;
    Widget? banner;
    try {
      banner = await _sdk.loadBanner();
    } catch (e) {
      debugPrint('Ads: no banner: $e');
    }
    // Dropped in the meantime.
    if (load != _bannerLoads) return;
    _bannerLoading = false;
    _banner = banner;
    if (banner != null) notifyListeners();
  }

  void _dropBanner() {
    if (_banner == null && !_bannerLoading) return;
    _bannerLoads++;
    _bannerLoading = false;
    _sdk.disposeBanner();
    if (_banner == null) return;
    _banner = null;
    notifyListeners();
  }

  /// The pacing of interstitials, all of it.
  bool mayShowInterstitial() {
    final now = _clock();
    return !_store.pro &&
        _store.progress.sessions >= interstitialFromSession &&
        _counts(now).interstitials < interstitialsPerDay &&
        _apart(_sessionStart, now) &&
        _apart(_store.ads.lastFullScreen, now);
  }

  /// A clock that was set back counts as time enough.
  bool _apart(DateTime? then, DateTime now) =>
      then == null ||
      now.isBefore(then) ||
      now.difference(then) >= AdTokens.interstitialGap;

  /// Shows an interstitial when the rules allow one and one is loaded. The
  /// caller goes on at once.
  void showInterstitial() {
    if (mayShowInterstitial() && _has(FullScreenAd.interstitial)) {
      _show(FullScreenAd.interstitial);
    }
  }

  /// Loans that can still be earned today.
  int get loansLeft => loansPerDay - _counts(_clock()).loans;

  /// Loads the ad of a loan ahead of [watchForLoan].
  void prepareLoan() => _rewardedReady();

  Future<bool> _rewardedReady() async {
    if (loansLeft <= 0) return false;
    if (!_started) await _refresh();
    if (!_started || _store.pro) return false;
    return _has(FullScreenAd.rewarded) || await _load(FullScreenAd.rewarded);
  }

  /// Shows a rewarded ad, waiting for it to load if need be. [onEarned] is
  /// called when the loan is due, which is before the ad is closed.
  Future<LoanResult> watchForLoan(VoidCallback onEarned) async {
    if (!await _rewardedReady()) return LoanResult.unavailable;
    var earned = false;
    final shown = await _show(
      FullScreenAd.rewarded,
      onEarned: () {
        earned = true;
        final counts = _counts(_clock());
        _store.ads = counts.copyWith(loans: counts.loans + 1);
        onEarned();
      },
    );
    if (!shown) return LoanResult.unavailable;
    return earned ? LoanResult.earned : LoanResult.closed;
  }

  Future<void> showPrivacyOptions() async {
    await _try('the privacy options', _sdk.showPrivacyOptions);
    await _tellAnalytics();
    await _allow();
  }

  /// Whether [ad] is loaded and not too old.
  bool _has(FullScreenAd ad) {
    final at = _loadedAt[ad];
    if (at == null) return false;
    final age = _clock().difference(at);
    return !age.isNegative && age < AdTokens.freshFor;
  }

  Future<bool> _load(FullScreenAd ad) => _loading[ad] ??=
      _try('loading the ${ad.name} ad', () => _sdk.load(ad)).then((loaded) {
        _loading.remove(ad);
        if (loaded) _loadedAt[ad] = _clock();
        return loaded;
      });

  /// Whether [ad] got on screen. Completes when it is closed.
  Future<bool> _show(FullScreenAd ad, {VoidCallback? onEarned}) async {
    _loadedAt.remove(ad);
    var shown = false;
    await _try(
      'showing the ${ad.name} ad',
      () => _sdk.show(
        ad,
        onShown: () {
          shown = true;
          _analytics.adShown(ad.name);
          final now = _clock();
          final counts = _counts(now);
          _store.ads = counts.copyWith(
            lastFullScreen: now,
            interstitials: ad == FullScreenAd.interstitial
                ? counts.interstitials + 1
                : null,
          );
        },
        onEarned: onEarned,
      ),
    );
    // The time to the next interstitial runs from the end of the ad.
    if (shown) _store.ads = _store.ads.copyWith(lastFullScreen: _clock());
    if (_shelf) _fill();
    return shown;
  }

  /// Whether [call] went through.
  Future<bool> _try(String what, Future<void> Function() call) async {
    try {
      await call();
      return true;
    } catch (e) {
      debugPrint('Ads: $what failed: $e');
      return false;
    }
  }
}
