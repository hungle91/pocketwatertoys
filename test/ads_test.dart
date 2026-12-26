import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/main.dart' show Sessions;
import 'package:pocketwatertoys/services/ads.dart';
import 'package:pocketwatertoys/services/analytics.dart';
import 'package:pocketwatertoys/services/phone_ads.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_ads.dart';
import 'fake_analytics.dart';

const gap = Duration(minutes: 3);
const second = Duration(seconds: 1);
const interstitial = FullScreenAd.interstitial;
const rewarded = FullScreenAd.rewarded;

void main() {
  late Store store;
  late FakeAds sdk;
  late Ads ads;
  late FakeAnalytics statistics;
  late DateTime now;

  void pass(Duration time) => now = now.add(time);

  /// The shelf comes into view, or is covered, and what follows has happened.
  Future<void> shelf([bool inView = true]) async {
    ads.shelfInView(inView);
    await pumpEventQueue();
  }

  /// Leaves a result card for the shelf.
  Future<void> leaveResult() async {
    ads.showInterstitial();
    await pumpEventQueue();
  }

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
    store.progress = store.progress.copyWith(sessions: 2);
    sdk = FakeAds();
    now = DateTime(2026, 12, 26, 9);
    statistics = FakeAnalytics();
    ads = Ads(
      store,
      sdk,
      Analytics(store, statistics, collect: true),
      clock: () => now,
    );
  });

  group('an interstitial', () {
    test('is not shown in the first session', () {
      store.progress = store.progress.copyWith(sessions: 1);
      pass(gap);
      expect(ads.mayShowInterstitial(), isFalse);
      store.progress = store.progress.copyWith(sessions: 2);
      expect(ads.mayShowInterstitial(), isTrue);
    });

    test('waits 3 minutes from the start of a session', () {
      expect(ads.mayShowInterstitial(), isFalse);
      pass(gap - second);
      expect(ads.mayShowInterstitial(), isFalse);
      pass(second);
      expect(ads.mayShowInterstitial(), isTrue);
    });

    test('comes with a new session only after 30 minutes away, and then '
        'waits again', () {
      store.progress = store.progress.copyWith(sessions: 0);
      final sessions = Sessions(store, onStart: ads.sessionStarted)..start();
      pass(gap);
      expect(store.progress.sessions, 1);
      expect(ads.mayShowInterstitial(), isFalse);

      sessions.left(now);
      pass(const Duration(minutes: 29));
      expect(sessions.back(now), isFalse);
      expect(ads.mayShowInterstitial(), isFalse);

      sessions.left(now);
      pass(const Duration(minutes: 30));
      expect(sessions.back(now), isTrue);
      expect(store.progress.sessions, 2);
      expect(ads.mayShowInterstitial(), isFalse);
      pass(gap);
      expect(ads.mayShowInterstitial(), isTrue);
    });

    test('waits 3 minutes from the end of the one before', () async {
      await shelf();
      pass(gap);
      sdk.playing = Completer();
      await leaveResult();
      expect(sdk.shown, [interstitial]);
      expect(store.ads.interstitials, 1);

      // Killed during the ad, the app still knows when it was shown.
      expect((await Store.load()).ads.lastFullScreen, now.toUtc());

      pass(const Duration(seconds: 30));
      sdk.playing!.complete();
      await pumpEventQueue();
      pass(gap - second);
      expect(ads.mayShowInterstitial(), isFalse);
      await leaveResult();
      expect(sdk.shown, hasLength(1));
      pass(second);
      expect(ads.mayShowInterstitial(), isTrue);
      await leaveResult();
      expect(sdk.shown, hasLength(2));
    });

    test('is shown 6 times a day at most', () async {
      await shelf();
      for (var i = 1; i <= 6; i++) {
        pass(gap);
        await leaveResult();
        expect(sdk.shown, hasLength(i));
      }
      pass(const Duration(hours: 5));
      expect(ads.mayShowInterstitial(), isFalse);
      await leaveResult();
      expect(sdk.shown, hasLength(6));

      // No seventh is loaded either.
      expect(sdk.count('load interstitial'), 6);
      await shelf(false);
      await shelf();
      expect(sdk.count('load interstitial'), 6);

      // The day is the one on the phone's clock.
      now = DateTime(2026, 12, 27, 0, 1);
      expect(ads.mayShowInterstitial(), isTrue);
      await shelf(false);
      await shelf();
      await leaveResult();
      expect(sdk.shown, hasLength(7));
      expect(store.ads.interstitials, 1);
      expect((await Store.load()).ads.day, 20261227);
    });

    test('also waits 3 minutes from a rewarded ad', () async {
      await shelf();
      pass(gap);
      expect(await ads.watchForLoan(() {}), LoanResult.earned);
      expect(ads.mayShowInterstitial(), isFalse);
      pass(gap - second);
      expect(ads.mayShowInterstitial(), isFalse);
      pass(second);
      expect(ads.mayShowInterstitial(), isTrue);
      expect(store.ads.interstitials, 0);
    });

    test('does not wait for a clock that was set back', () async {
      await shelf();
      pass(gap);
      await leaveResult();
      expect(ads.mayShowInterstitial(), isFalse);
      now = now.subtract(const Duration(minutes: 30));
      expect(ads.mayShowInterstitial(), isTrue);
    });

    test('is not shown to an owner of Pro', () async {
      await shelf();
      pass(gap);
      store.pro = true;
      expect(ads.mayShowInterstitial(), isFalse);
      await leaveResult();
      expect(sdk.shown, isEmpty);
    });

    test('is shown only when loaded, and counted only when shown', () async {
      sdk.none.add(interstitial);
      await shelf();
      pass(gap);
      await leaveResult();
      expect(sdk.calls, isNot(contains('show interstitial')));

      sdk.none.clear();
      sdk.failShow = true;
      await shelf(false);
      await shelf();
      await leaveResult();
      expect(sdk.calls, contains('show interstitial'));
      expect(store.ads.interstitials, 0);
      expect(store.ads.lastFullScreen, isNull);
      expect(ads.mayShowInterstitial(), isTrue);
    });

    test('is not loaded in the first session, and loaded again once it is '
        'an hour old', () async {
      store.progress = store.progress.copyWith(sessions: 1);
      await shelf();
      expect(sdk.calls, isNot(contains('load interstitial')));

      store.progress = store.progress.copyWith(sessions: 2);
      ads.sessionStarted();
      await pumpEventQueue();
      expect(sdk.count('load interstitial'), 1);

      pass(const Duration(hours: 1));
      await leaveResult();
      expect(sdk.shown, isEmpty);
      await shelf(false);
      await shelf();
      expect(sdk.count('load interstitial'), 2);
      await leaveResult();
      expect(sdk.shown, [interstitial]);
    });
  });

  group('a loan', () {
    test('is earned 3 times a day at most', () async {
      await shelf();
      var earned = 0;
      for (var left = 3; left > 0; left--) {
        expect(ads.loansLeft, left);
        expect(await ads.watchForLoan(() => earned++), LoanResult.earned);
      }
      expect(earned, 3);
      expect(ads.loansLeft, 0);
      expect(await ads.watchForLoan(() => earned++), LoanResult.unavailable);
      expect(sdk.shown, hasLength(3));
      expect((await Store.load()).ads.loans, 3);

      now = DateTime(2026, 12, 27, 0, 1);
      expect(ads.loansLeft, 3);
    });

    test('is earned in the first session too', () async {
      store.progress = store.progress.copyWith(sessions: 1);
      await shelf();
      expect(await ads.watchForLoan(() {}), LoanResult.earned);
    });

    test('is not used up by an ad that was closed early', () async {
      await shelf();
      sdk.earns = false;
      var earned = false;
      final result = await ads.watchForLoan(() => earned = true);
      expect(result, LoanResult.closed);
      expect(earned, isFalse);
      expect(ads.loansLeft, 3);
    });

    test('is due while its ad is still on screen', () async {
      await shelf();
      ads.prepareLoan();
      await pumpEventQueue();
      expect(sdk.loaded, contains(rewarded));

      var earned = false;
      final watching = ads.watchForLoan(() => earned = true);
      await pumpEventQueue();
      expect(sdk.count('load rewarded'), 1);
      expect(earned, isTrue);
      expect(ads.loansLeft, 2);
      expect(await watching, LoanResult.earned);
    });

    test(
      'waits for an ad that still loads, and says when there is none',
      () async {
        await shelf();
        final loading = sdk.loading = Completer();
        ads.prepareLoan();
        var done = false;
        final watching = ads.watchForLoan(() {})
          ..whenComplete(() => done = true);
        await pumpEventQueue();
        expect(done, isFalse);
        expect(sdk.count('load rewarded'), 1);
        sdk.loading = null;
        loading.complete();
        expect(await watching, LoanResult.earned);

        sdk.none.add(rewarded);
        expect(await ads.watchForLoan(() {}), LoanResult.unavailable);
        sdk.none.clear();
        sdk.failShow = true;
        expect(await ads.watchForLoan(() {}), LoanResult.unavailable);
        expect(ads.loansLeft, 2);
      },
    );

    test('asks UMP again when the launch had no network', () async {
      sdk.offline = true;
      await shelf();
      expect(await ads.watchForLoan(() {}), LoanResult.unavailable);
      sdk.offline = false;
      expect(await ads.watchForLoan(() {}), LoanResult.earned);
    });
  });

  group('statistics:', () {
    test('follow what UMP says, once it has answered', () async {
      expect(statistics.consent, isNull);
      await shelf();
      expect(statistics.consent, isTrue);
      expect(statistics.enabled, isTrue);
    });

    test('in the EEA they wait for the form and follow a change', () async {
      sdk
        ..eea = true
        ..agrees = false;
      final form = sdk.form = Completer();
      await shelf();
      expect(statistics.consent, isNull);
      form.complete();
      await pumpEventQueue();
      expect(statistics.enabled, isFalse);
      expect(statistics.consent, isFalse);

      sdk.agrees = true;
      await ads.showPrivacyOptions();
      await pumpEventQueue();
      expect(statistics.enabled, isTrue);
    });

    test('do not wait for the ad SDK to start', () async {
      // Remembered from an earlier launch, so the SDK starts at once.
      sdk.mayRequest = true;
      final starting = sdk.starting = Completer();
      await shelf();
      expect(statistics.consent, isTrue);
      starting.complete();
    });

    test('stay as they were without a network', () async {
      sdk.offline = true;
      statistics.enabled = true;
      await shelf();
      expect(statistics.consent, isNull);
      expect(statistics.enabled, isTrue);
    });

    test('are off when the answer cannot be read', () async {
      sdk.failStatistics = true;
      statistics.enabled = true;
      await shelf();
      expect(statistics.enabled, isFalse);
    });

    test('are asked about for an owner of Pro too', () async {
      store.pro = true;
      await shelf();
      expect(statistics.consent, isTrue);
    });

    test('count the ads that get on screen', () async {
      await shelf();
      pass(gap);
      await leaveResult();
      await ads.watchForLoan(() {});
      await pumpEventQueue();
      expect(statistics.lines, [
        'ad_shown {type: interstitial}',
        'ad_shown {type: rewarded}',
      ]);
    });

    test('only the fourth digit of UMP allows them', () {
      for (final yes in ['1111', '2221', '0001']) {
        expect(consentsToStatistics(yes), isTrue, reason: yes);
      }
      for (final no in [null, '', '111', '1112', '1110', '1113', '1114']) {
        expect(consentsToStatistics(no), isFalse, reason: '$no');
      }
    });
  });

  group('consent:', () {
    test('nothing is asked before the shelf is first seen', () async {
      ads.sessionStarted();
      ads.showInterstitial();
      await pumpEventQueue();
      expect(sdk.calls, isEmpty);
    });

    test(
      'where none is needed, the SDK starts once and the ads load',
      () async {
        await shelf();
        expect(sdk.calls, [
          'updateConsent',
          'canRequestAds',
          'showConsentForm',
          'canRequestAds',
          'start',
          'loadBanner',
          'load interstitial',
        ]);
        expect(sdk.forms, 0);
        expect(ads.privacyOptions, isFalse);
        expect(ads.banner, isNotNull);

        // UMP is asked once per launch.
        await shelf(false);
        await shelf();
        expect(sdk.count('updateConsent'), 1);
        expect(sdk.count('start'), 1);
      },
    );

    test('in the EEA no ad is asked for before the form is answered', () async {
      sdk.eea = true;
      final form = sdk.form = Completer();
      await shelf();
      expect(sdk.forms, 1);
      expect(sdk.calls, isNot(contains('start')));
      expect(ads.banner, isNull);
      ads.prepareLoan();
      await pumpEventQueue();
      expect(sdk.calls.where((call) => call.startsWith('load')), isEmpty);

      form.complete();
      await pumpEventQueue();
      expect(sdk.count('start'), 1);
      expect(ads.banner, isNotNull);
      expect(ads.privacyOptions, isTrue);
    });

    test('an answer of an earlier launch starts the ads while UMP is asked '
        'again', () async {
      sdk
        ..eea = true
        ..mayRequest = true;
      final updating = sdk.updating = Completer();
      await shelf();
      expect(sdk.count('start'), 1);
      expect(ads.banner, isNotNull);

      updating.complete();
      await pumpEventQueue();
      expect(sdk.forms, 0);
      expect(sdk.count('start'), 1);
      expect(sdk.count('loadBanner'), 1);
    });

    test('without a network there are no ads, and UMP is asked again each '
        'time the shelf is seen', () async {
      sdk.offline = true;
      await shelf();
      expect(sdk.calls, isNot(contains('start')));
      expect(ads.banner, isNull);

      await shelf(false);
      await shelf();
      expect(sdk.count('updateConsent'), 2);
      expect(sdk.calls, isNot(contains('start')));

      sdk.offline = false;
      await shelf(false);
      await shelf();
      expect(sdk.count('start'), 1);
      expect(ads.banner, isNotNull);
    });

    test('an owner of Pro answers the form, and the SDK stays off', () async {
      store.pro = true;
      sdk.eea = true;
      await shelf();
      expect(sdk.forms, 1);
      expect(ads.privacyOptions, isTrue);
      expect(sdk.calls, isNot(contains('start')));

      // After a refund the ads start.
      store.pro = false;
      await pumpEventQueue();
      expect(sdk.count('start'), 1);
      expect(ads.banner, isNotNull);
    });

    test(
      'an SDK that does not start is tried again, and shows no ad',
      () async {
        sdk.failStart = true;
        await shelf();
        expect(sdk.calls, isNot(contains('loadBanner')));
        sdk.failStart = false;
        await shelf(false);
        await shelf();
        expect(sdk.count('start'), 2);
        expect(ads.banner, isNotNull);
      },
    );

    test('the privacy options open the form of UMP again', () async {
      await shelf();
      await ads.showPrivacyOptions();
      expect(sdk.privacyForms, 1);
    });
  });

  group('the banner', () {
    test(
      'goes when a page covers the shelf and loads again after it',
      () async {
        await shelf();
        expect(sdk.count('loadBanner'), 1);
        var changes = 0;
        ads.addListener(() => changes++);

        await shelf(false);
        expect(ads.banner, isNull);
        expect(sdk.count('disposeBanner'), 1);
        expect(changes, 1);

        await shelf();
        expect(ads.banner, isNotNull);
        expect(sdk.count('loadBanner'), 2);
        expect(changes, 2);
      },
    );

    test('that arrives after the shelf was covered is not shown', () async {
      final loading = sdk.loading = Completer();
      await shelf();
      await shelf(false);
      expect(sdk.count('disposeBanner'), 1);
      loading.complete();
      await pumpEventQueue();
      expect(ads.banner, isNull);
    });

    test(
      'goes at once when Pro is bought, and nothing is loaded after',
      () async {
        await shelf();
        expect(ads.banner, isNotNull);
        store.pro = true;
        expect(ads.banner, isNull);
        expect(sdk.count('disposeBanner'), 1);

        final calls = sdk.calls.length;
        await shelf(false);
        await shelf();
        ads.sessionStarted();
        ads.prepareLoan();
        await pumpEventQueue();
        expect(sdk.calls, hasLength(calls));
      },
    );

    test('is not loaded for a shelf without a slot', () async {
      ads.shelfInView(true, slot: false);
      await pumpEventQueue();
      expect(sdk.calls, contains('start'));
      expect(sdk.calls, isNot(contains('loadBanner')));
    });

    test(
      'that is not there leaves the app alone, and is tried again',
      () async {
        sdk.none.add(null);
        await shelf();
        expect(ads.banner, isNull);
        sdk.none.clear();
        await shelf(false);
        await shelf();
        expect(ads.banner, isNotNull);
      },
    );
  });

  test('the ads are muted with the sound of the app', () async {
    store.settings = store.settings.copyWith(sound: false);
    await shelf();
    expect(sdk.muted, isTrue);
    store.settings = store.settings.copyWith(sound: true);
    expect(sdk.muted, isFalse);
  });

  test('every ad request is not personalised and asks for restricted data '
      'processing', () {
    expect(adRequest().nonPersonalizedAds, isTrue);
    expect(adRequest().extras, {'rdp': '1'});

    // No request is built anywhere else, and only one file knows the plugin.
    final sources = {
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart')) f.path: f.readAsStringSync(),
    };
    expect([
      for (final s in sources.values) ...'AdRequest('.allMatches(s),
    ], hasLength(1));
    expect(
      [
        for (final MapEntry(:key, :value) in sources.entries)
          if (value.contains('package:google_mobile_ads')) key,
      ],
      ['lib/services/phone_ads.dart'],
    );
  });
}
