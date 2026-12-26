import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';

import '../theme/tokens.dart';
import 'ads.dart';

// `--dart-define` switches for trying things out: test ads in a release
// build, UMP as in the EEA, and a real phone as a UMP test device.
const _testAds = bool.fromEnvironment('TEST_ADS');
const _debugEea = bool.fromEnvironment('UMP_DEBUG_EEA');
const _testDevice = String.fromEnvironment('UMP_TEST_DEVICE');

const _real = 'ca-app-pub-6788084596628041';

/// Google's sample account. Its ads are test ads.
const _sample = 'ca-app-pub-3940256099942544';

// (Android, iOS)
const _realUnits = {
  null: ('$_real/4286527964', '$_real/3800131162'),
  FullScreenAd.interstitial: ('$_real/4414374686', '$_real/9982396130'),
  FullScreenAd.rewarded: ('$_real/9894077866', '$_real/9587965266'),
};
const _sampleUnits = {
  null: ('$_sample/6300978111', '$_sample/2934735716'),
  FullScreenAd.interstitial: ('$_sample/1033173712', '$_sample/4411468910'),
  FullScreenAd.rewarded: ('$_sample/5224354917', '$_sample/1712485313'),
};

/// The request of every ad: never personalised, and with restricted data
/// processing (docs/system-design.md, section 6.2). No other place may build
/// one.
AdRequest adRequest() =>
    const AdRequest(nonPersonalizedAds: true, extras: {'rdp': '1'});

/// AdMob and UMP, through the `google_mobile_ads` plugin. Calls that wait for
/// the network give up after [AdTokens.answerWithin]; the ones that wait for
/// the player have no limit.
class PhoneAds implements AdSdk {
  final _ios = defaultTargetPlatform == TargetPlatform.iOS;
  BannerAd? _banner;
  final _loaded = <FullScreenAd, AdWithoutView>{};

  /// The ad unit of [ad], or of the banner. Only a release build asks for
  /// real ads.
  String _unit(FullScreenAd? ad) {
    final units = kReleaseMode && !_testAds ? _realUnits : _sampleUnits;
    final (android, ios) = units[ad]!;
    return _ios ? ios : android;
  }

  static StateError _error(FormError error) =>
      StateError('UMP ${error.errorCode}: ${error.message}');

  @override
  Future<void> updateConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(
        consentDebugSettings: _debugEea || _testDevice.isNotEmpty
            ? ConsentDebugSettings(
                debugGeography: _debugEea
                    ? DebugGeography.debugGeographyEea
                    : null,
                testIdentifiers: [if (_testDevice.isNotEmpty) _testDevice],
              )
            : null,
      ),
      done.complete,
      (error) => done.completeError(_error(error)),
    );
    return done.future.timeout(AdTokens.answerWithin);
  }

  @override
  Future<void> showConsentForm() async {
    final status = await ConsentInformation.instance.getConsentStatus().timeout(
      AdTokens.answerWithin,
    );
    if (status != ConsentStatus.required) return;
    final loaded = Completer<ConsentForm>();
    ConsentForm.loadConsentForm(
      loaded.complete,
      (error) => loaded.completeError(_error(error)),
    );
    final form = await loaded.future.timeout(AdTokens.answerWithin);
    final closed = Completer<void>();
    form.show(
      (error) => error == null
          ? closed.complete()
          : closed.completeError(_error(error)),
    );
    try {
      await closed.future;
    } finally {
      form.dispose();
    }
  }

  @override
  Future<bool> canRequestAds() => ConsentInformation.instance
      .canRequestAds()
      .timeout(AdTokens.answerWithin);

  @override
  Future<bool> privacyOptionsRequired() async {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus()
        .timeout(AdTokens.answerWithin);
    return status == PrivacyOptionsRequirementStatus.required;
  }

  @override
  Future<void> showPrivacyOptions() async {
    FormError? failed;
    await ConsentForm.showPrivacyOptionsForm((error) => failed = error);
    if (failed case final error?) throw _error(error);
  }

  @override
  Future<bool> statisticsAllowed() async {
    final status = await ConsentInformation.instance.getConsentStatus().timeout(
      AdTokens.answerWithin,
    );
    if (status == ConsentStatus.notRequired) return true;
    // UMP writes into the default preferences of the app, which on Android are
    // not where `SharedPreferencesAsync` looks on its own.
    final prefs = SharedPreferencesAsync(
      options: _ios
          ? const SharedPreferencesOptions()
          : const SharedPreferencesAsyncAndroidOptions(
              backend: SharedPreferencesAndroidBackendLibrary.SharedPreferences,
            ),
    );
    return consentsToStatistics(await prefs.getString('UMP_consentModeValues'));
  }

  @override
  Future<void> start() async {
    final ads = MobileAds.instance;
    await ads
        .updateRequestConfiguration(
          RequestConfiguration(
            maxAdContentRating: MaxAdContentRating.t,
            ageRestrictedTreatment: AgeRestrictedTreatment.unspecified,
          ),
        )
        .timeout(AdTokens.answerWithin);
    await ads.initialize().timeout(AdTokens.answerWithin);
  }

  @override
  Future<void> setMuted(bool muted) =>
      MobileAds.instance.setAppMuted(muted).timeout(AdTokens.answerWithin);

  @override
  Future<Widget> loadBanner() {
    disposeBanner();
    final loaded = Completer<Widget>();
    // A banner that renews itself reports again; only the first load counts.
    final banner = _banner = BannerAd(
      size: AdSize(
        width: AdTokens.bannerWidth.toInt(),
        height: AdTokens.bannerHeight.toInt(),
      ),
      adUnitId: _unit(null),
      request: adRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (loaded.isCompleted) return;
          loaded.complete(AdWidget(ad: ad as BannerAd));
        },
        onAdFailedToLoad: (_, error) {
          if (!loaded.isCompleted) loaded.completeError(StateError('$error'));
        },
      ),
    );
    banner.load();
    return loaded.future.timeout(
      AdTokens.answerWithin,
      onTimeout: () {
        if (_banner == banner) disposeBanner();
        throw TimeoutException('banner');
      },
    );
  }

  @override
  void disposeBanner() {
    _banner?.dispose();
    _banner = null;
  }

  @override
  Future<void> load(FullScreenAd ad) async {
    final loaded = Completer<AdWithoutView>();
    void failed(LoadAdError error) =>
        loaded.completeError(StateError('$error'));
    switch (ad) {
      case FullScreenAd.interstitial:
        InterstitialAd.load(
          adUnitId: _unit(ad),
          request: adRequest(),
          adLoadCallback: InterstitialAdLoadCallback(
            onAdLoaded: loaded.complete,
            onAdFailedToLoad: failed,
          ),
        );
      case FullScreenAd.rewarded:
        RewardedAd.load(
          adUnitId: _unit(ad),
          request: adRequest(),
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: loaded.complete,
            onAdFailedToLoad: failed,
          ),
        );
    }
    var gaveUp = false;
    // An ad that arrives after the time limit is not kept.
    loaded.future.then((late) {
      if (gaveUp) late.dispose();
    }, onError: (_) {});
    try {
      final it = await loaded.future.timeout(AdTokens.answerWithin);
      _loaded[ad]?.dispose();
      _loaded[ad] = it;
    } on TimeoutException {
      gaveUp = true;
      rethrow;
    }
  }

  @override
  Future<void> show(
    FullScreenAd ad, {
    required VoidCallback onShown,
    VoidCallback? onEarned,
  }) async {
    final loaded = _loaded.remove(ad);
    if (loaded == null) throw StateError('no ${ad.name} ad is loaded');
    final closed = Completer<void>();
    FullScreenContentCallback<T> callback<T extends Ad>() =>
        FullScreenContentCallback(
          onAdShowedFullScreenContent: (_) => onShown(),
          onAdDismissedFullScreenContent: (_) {
            if (!closed.isCompleted) closed.complete();
          },
          onAdFailedToShowFullScreenContent: (_, error) {
            if (!closed.isCompleted) closed.completeError(StateError('$error'));
          },
        );
    try {
      switch (loaded) {
        case InterstitialAd():
          loaded.fullScreenContentCallback = callback();
          await loaded.show();
        case RewardedAd():
          loaded.fullScreenContentCallback = callback();
          await loaded.show(onUserEarnedReward: (_, _) => onEarned?.call());
        default:
          throw StateError('cannot show $loaded');
      }
      // Lasts as long as the player takes with the ad.
      await closed.future;
    } finally {
      loaded.dispose();
    }
  }
}
