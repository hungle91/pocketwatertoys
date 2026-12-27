import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/services/analytics.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_analytics.dart';

void main() {
  late Store store;
  late FakeAnalytics sdk;

  Analytics launch({bool collect = true}) =>
      Analytics(store, sdk, collect: collect);

  /// UMP has answered.
  Future<void> answer(Analytics analytics, bool allowed) async {
    analytics.consent(allowed);
    await pumpEventQueue();
  }

  void statistics(bool on) =>
      store.settings = store.settings.copyWith(statistics: on);

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
    sdk = FakeAnalytics();
  });

  test('nothing is sent before UMP has answered', () async {
    final analytics = launch();
    analytics.roundStarted('rings', 'free');
    await pumpEventQueue();
    expect(sdk.enabled, isFalse);
    expect(sdk.events, isEmpty);
  });

  test('with consent the six events go out as designed', () async {
    final analytics = launch();
    await answer(analytics, true);
    analytics.roundStarted('rings', 'free');
    analytics.roundDone('hoops', 'daily', seconds: 42.3, pumps: 17);
    analytics.roundStarted('rings', 'challenge', challenge: 'rings.3');
    analytics.roundDone(
      'rings',
      'challenge',
      seconds: 9.5,
      pumps: 80,
      challenge: 'rings.3',
      stars: 2,
    );
    analytics.dailyDone('rings', streak: 3);
    analytics.proViewed(ProSource.shelf);
    analytics.proPurchased(ProSource.skin);
    analytics.adShown('rewarded');
    analytics.shared('hoops', 'daily');
    await pumpEventQueue();
    expect(sdk.consent, isTrue);
    expect(sdk.lines, [
      'round_start {toy: rings, mode: free}',
      'round_done {toy: hoops, mode: daily, seconds: 42.3, pumps: 17}',
      'round_start {toy: rings, mode: challenge, challenge: rings.3}',
      'round_done {toy: rings, mode: challenge, seconds: 9.5, pumps: 80, '
          'challenge: rings.3, stars: 2}',
      'daily_done {toy: rings, streak: 3}',
      'pro_view {source: shelf}',
      'pro_purchase {source: skin}',
      'ad_shown {type: rewarded}',
      'share {toy: hoops, mode: daily}',
    ]);
  });

  test('without consent nothing is sent, also after a yes', () async {
    final analytics = launch();
    await answer(analytics, true);
    await answer(analytics, false);
    analytics.roundStarted('rings', 'free');
    await pumpEventQueue();
    expect(sdk.consent, isFalse);
    expect(sdk.events, isEmpty);
  });

  test('the switch stops collection and erases, once', () async {
    final analytics = launch();
    await answer(analytics, true);
    statistics(false);
    store.settings = store.settings.copyWith(sound: false);
    analytics.roundStarted('rings', 'free');
    await pumpEventQueue();
    expect(sdk.enabled, isFalse);
    expect(sdk.events, isEmpty);
    expect(sdk.resets, 1);

    statistics(true);
    analytics.roundStarted('rings', 'free');
    await pumpEventQueue();
    expect(sdk.names, ['round_start']);
    expect(sdk.resets, 1);
  });

  test('a switch that is off outweighs a yes of UMP, at any launch', () async {
    statistics(false);
    sdk.enabled = true;
    final analytics = launch();
    await pumpEventQueue();
    expect(sdk.enabled, isFalse);
    await answer(analytics, true);
    expect(sdk.consent, isTrue);
    expect(sdk.enabled, isFalse);
    expect(sdk.resets, 0);
  });

  test('until UMP answers, the launch before decides', () async {
    sdk.enabled = true;
    launch().roundDone('rings', 'free', seconds: 1, pumps: 1);
    await pumpEventQueue();
    expect(sdk.names, ['round_done']);
  });

  test('a build that does not collect sends nothing', () async {
    sdk.enabled = true;
    final analytics = launch(collect: false);
    await answer(analytics, true);
    analytics.roundStarted('rings', 'free');
    await pumpEventQueue();
    expect(sdk.enabled, isFalse);
    expect(sdk.events, isEmpty);
  });

  test('a failing SDK is left behind', () async {
    sdk.fail = true;
    final analytics = launch();
    await answer(analytics, true);
    analytics.roundStarted('rings', 'free');
    statistics(false);
    await pumpEventQueue();
    sdk.fail = false;
    statistics(true);
    analytics.roundStarted('rings', 'free');
    await pumpEventQueue();
    expect(sdk.names, ['round_start']);
  });
}
