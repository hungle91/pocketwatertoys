import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:pocketwatertoys/services/ads.dart';

/// An ad SDK that does what the test tells it to and writes down its calls.
class FakeAds implements AdSdk {
  static const banner = Key('banner');

  /// Every call that needs the network throws.
  bool offline = false;

  /// The phone is where the law asks for consent.
  bool eea = false;

  /// UMP lets the app ask for ads: it remembers an answer of an earlier
  /// launch, or has learned in this one that none is needed.
  bool mayRequest = false;

  bool failStart = false, failShow = false;

  /// Ads that are not there to load. Null is the banner.
  final none = <FullScreenAd?>{};

  /// While set: the consent update waits, the consent form stays open, loads
  /// wait, and a full-screen ad stays on screen.
  Completer<void>? updating, form, starting, loading, playing;

  /// The answer in the consent form, and whether it can be read.
  bool agrees = true, failStatistics = false;

  /// Whether a rewarded ad is watched up to its reward.
  bool earns = true;

  final calls = <String>[];
  final loaded = <FullScreenAd>{};
  final shown = <FullScreenAd>[];
  bool _formDue = false;
  bool? muted;
  int forms = 0, privacyForms = 0;

  /// How often [call] was made.
  int count(String call) => calls.where((c) => c == call).length;

  @override
  Future<void> updateConsent() async {
    calls.add('updateConsent');
    await updating?.future;
    if (offline) throw TimeoutException('consent');
    _formDue = eea && !mayRequest;
    if (!eea) mayRequest = true;
  }

  @override
  Future<void> showConsentForm() async {
    calls.add('showConsentForm');
    if (!_formDue) return;
    if (offline) throw TimeoutException('form');
    forms++;
    await form?.future;
    _formDue = false;
    mayRequest = true;
  }

  @override
  Future<bool> canRequestAds() async {
    calls.add('canRequestAds');
    return mayRequest;
  }

  @override
  Future<bool> privacyOptionsRequired() async => eea;

  @override
  Future<bool> statisticsAllowed() async {
    if (failStatistics) throw StateError('no values');
    return !eea || (!_formDue && agrees);
  }

  @override
  Future<void> showPrivacyOptions() async => privacyForms++;

  @override
  Future<void> start() async {
    calls.add('start');
    await starting?.future;
    if (failStart) throw StateError('no start');
  }

  @override
  Future<void> setMuted(bool muted) async => this.muted = muted;

  @override
  Future<Widget> loadBanner() async {
    calls.add('loadBanner');
    await loading?.future;
    if (offline || none.contains(null)) throw StateError('no banner');
    return const SizedBox.expand(key: banner);
  }

  @override
  void disposeBanner() => calls.add('disposeBanner');

  @override
  Future<void> load(FullScreenAd ad) async {
    calls.add('load ${ad.name}');
    await loading?.future;
    if (offline || none.contains(ad)) throw StateError('no ${ad.name}');
    loaded.add(ad);
  }

  @override
  Future<void> show(
    FullScreenAd ad, {
    required VoidCallback onShown,
    VoidCallback? onEarned,
  }) async {
    calls.add('show ${ad.name}');
    if (!loaded.remove(ad) || failShow) throw StateError('nothing to show');
    shown.add(ad);
    onShown();
    await playing?.future;
    if (earns) onEarned?.call();
  }
}
