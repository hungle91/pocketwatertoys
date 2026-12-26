import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/services/analytics.dart';
import 'package:pocketwatertoys/services/purchases.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_analytics.dart';
import 'fake_billing.dart';

void main() {
  late FakeBilling billing;
  late Store store;
  late FakeAnalytics statistics;

  Future<Purchases> open() async {
    store = await Store.load();
    final analytics = Analytics(store, statistics, collect: true)
      ..consent(true);
    final purchases = Purchases(store, billing, analytics);
    await pumpEventQueue();
    return purchases;
  }

  /// The app is closed and launched again on the same phone.
  Future<Purchases> relaunch() async {
    await pumpEventQueue();
    return open();
  }

  List<String> reported() => [
    for (final (name, parameters) in statistics.events)
      '$name ${parameters['source']}',
  ];

  /// Starts the app's purchases on a phone that has [saved] Pro or not, and
  /// waits for the store's answer at launch.
  Future<Purchases> launch({bool saved = false}) {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          if (saved) 'pro': '{"v":1,"owned":true}',
        });
    return open();
  }

  Future<bool> savedAfterRestart() async {
    await pumpEventQueue();
    return (await Store.load()).pro;
  }

  setUp(() {
    billing = FakeBilling();
    statistics = FakeAnalytics();
  });

  group('statistics', () {
    test('a purchase is reported once, with where it started', () async {
      final purchases = await launch();
      await purchases.buy(ProSource.shelf);
      await purchases.reconcile();
      billing.say(BillingEvent.bought);
      await relaunch();
      expect(reported(), ['pro_purchase shelf']);
    });

    test('a purchase approved while the app is open', () async {
      final purchases = await launch();
      billing.outcome = BillingEvent.pending;
      await purchases.buy(ProSource.skin);
      expect(reported(), isEmpty);
      billing.owned = Ownership.owned;
      billing.say(BillingEvent.changed);
      await pumpEventQueue();
      expect(reported(), ['pro_purchase skin']);
    });

    test('a purchase approved before the next launch', () async {
      final purchases = await launch();
      billing.outcome = BillingEvent.pending;
      await purchases.buy(ProSource.settings);
      billing.owned = Ownership.owned;
      await relaunch();
      await relaunch();
      expect(reported(), ['pro_purchase settings']);
    });

    test('what is restored is not a purchase', () async {
      billing.owned = Ownership.owned;
      final purchases = await launch();
      await purchases.restore();
      billing.outcome = BillingEvent.failed;
      expect(await purchases.buy(ProSource.shelf), BuyResult.restored);
      await relaunch();
      expect(reported(), isEmpty);
    });

    test('a purchase given up is not reported when restored', () async {
      final purchases = await launch();
      billing.outcome = BillingEvent.canceled;
      await purchases.buy(ProSource.shelf);
      billing.owned = Ownership.owned;
      await purchases.restore();
      await pumpEventQueue();
      expect(reported(), isEmpty);
    });

    test('a later try is reported with its own way in', () async {
      final purchases = await launch();
      billing.outcome = BillingEvent.pending;
      await purchases.buy(ProSource.shelf);
      billing
        ..outcome = BillingEvent.changed
        ..owned = Ownership.owned;
      await purchases.buy(ProSource.skin);
      await pumpEventQueue();
      expect(reported(), ['pro_purchase skin']);
    });

    test('Google Play forgets a purchase that was declined', () async {
      billing.reportsPending = true;
      var purchases = await launch();
      billing.outcome = BillingEvent.pending;
      await purchases.buy(ProSource.shelf);
      billing.owned = Ownership.none;
      purchases = await relaunch();
      billing.owned = Ownership.owned;
      await purchases.restore();
      await pumpEventQueue();
      expect(reported(), isEmpty);
    });

    test('the App Store cannot tell, so it is kept for the approval', () async {
      final purchases = await launch();
      billing.outcome = BillingEvent.pending;
      await purchases.buy(ProSource.shelf);
      await relaunch();
      billing.owned = Ownership.owned;
      await relaunch();
      expect(reported(), ['pro_purchase shelf']);
    });

    test('the page is counted, but not for an owner', () async {
      final purchases = await launch();
      purchases.pageOpened(ProSource.settings);
      await purchases.buy(ProSource.settings);
      purchases.pageOpened(ProSource.settings);
      await pumpEventQueue();
      expect(reported(), ['pro_view settings', 'pro_purchase settings']);
    });
  });

  test('a purchase turns Pro on and it stays on', () async {
    final purchases = await launch();
    expect(store.pro, isFalse);

    expect(await purchases.buy(ProSource.shelf), BuyResult.bought);
    expect(store.pro, isTrue);
    expect(purchases.busy, isFalse);
    expect(await savedAfterRestart(), isTrue);

    await launch(saved: true);
    expect(store.pro, isTrue);
  });

  test('a cancelled purchase changes nothing', () async {
    final purchases = await launch();
    billing.outcome = BillingEvent.canceled;
    expect(await purchases.buy(ProSource.shelf), BuyResult.canceled);
    expect(store.pro, isFalse);
    expect(purchases.pending, isFalse);
    expect(purchases.busy, isFalse);
  });

  for (final (store_, outcome) in [
    ('Google Play', BillingEvent.failed),
    ('the App Store', null),
  ]) {
    test('a purchase that fails on $store_ changes nothing', () async {
      final purchases = await launch();
      billing.outcome = outcome;
      expect(await purchases.buy(ProSource.shelf), BuyResult.failed);
      expect(store.pro, isFalse);
      expect(purchases.busy, isFalse);

      // It asked the store again, which could have said "owned".
      expect(billing.asked, 2);
    });
  }

  test('a purchase that fails because Pro is owned restores it', () async {
    final purchases = await launch();
    billing
      ..outcome = BillingEvent.failed
      ..owned = Ownership.owned;
    expect(await purchases.buy(ProSource.shelf), BuyResult.restored);
    expect(store.pro, isTrue);
  });

  test('on iOS a purchase counts once the entitlements show it', () async {
    final purchases = await launch();
    billing
      ..outcome = BillingEvent.changed
      ..owned = Ownership.owned;
    expect(await purchases.buy(ProSource.shelf), BuyResult.bought);
    expect(store.pro, isTrue);
  });

  test(
    'on iOS a purchase that StoreKit cannot verify does not count',
    () async {
      final purchases = await launch();
      billing.outcome = BillingEvent.changed;
      expect(await purchases.buy(ProSource.shelf), BuyResult.failed);
      expect(store.pro, isFalse);
    },
  );

  test(
    'a purchase that waits for approval turns Pro on when approved',
    () async {
      for (final approval in [BillingEvent.bought, BillingEvent.changed]) {
        billing = FakeBilling()..outcome = BillingEvent.pending;
        final purchases = await launch();
        expect(await purchases.buy(ProSource.shelf), BuyResult.pending);
        expect(purchases.pending, isTrue);
        expect(store.pro, isFalse);
        expect(await savedAfterRestart(), isFalse);

        billing
          ..owned = Ownership.owned
          ..say(approval);
        await pumpEventQueue();
        expect(store.pro, isTrue, reason: '$approval');
        expect(purchases.pending, isFalse);
      }
    },
  );

  test('Google Play still knows a waiting purchase after a restart', () async {
    billing.owned = Ownership.pending;
    final purchases = await launch();
    expect(purchases.pending, isTrue);
    expect(store.pro, isFalse);

    // It was not paid in the end.
    billing.owned = Ownership.none;
    await purchases.reconcile();
    expect(purchases.pending, isFalse);
  });

  test(
    'restoring finds Pro, finds nothing, or cannot reach the store',
    () async {
      final purchases = await launch();
      expect(await purchases.restore(), Ownership.none);
      expect(store.pro, isFalse);
      expect(billing.synced, 1);

      billing.offline = true;
      expect(await purchases.restore(), Ownership.unknown);
      expect(store.pro, isFalse);

      billing
        ..offline = false
        ..owned = Ownership.owned;
      final restoring = purchases.restore();
      expect(purchases.busy, isTrue);
      expect(await restoring, Ownership.owned);
      expect(purchases.busy, isFalse);
      expect(store.pro, isTrue);
      expect(await savedAfterRestart(), isTrue);
    },
  );

  test('the launch never asks the player to sign in', () async {
    await launch();
    expect(billing.asked, 1);
    expect(billing.synced, 0);
  });

  test('a new phone gets Pro from the store without a restore', () async {
    billing.owned = Ownership.owned;
    await launch();
    expect(store.pro, isTrue);
    expect(await savedAfterRestart(), isTrue);
  });

  test('a refund turns Pro off: on iOS with its event, on Android with the '
      'next question', () async {
    billing.owned = Ownership.owned;
    var purchases = await launch(saved: true);
    expect(store.pro, isTrue);
    billing
      ..owned = Ownership.none
      ..say(BillingEvent.changed);
    await pumpEventQueue();
    expect(store.pro, isFalse);
    expect(await savedAfterRestart(), isFalse);

    billing.owned = Ownership.owned;
    purchases = await launch(saved: true);
    billing.owned = Ownership.none;
    expect(store.pro, isTrue);
    await purchases.reconcile();
    expect(store.pro, isFalse);
  });

  test(
    'Pro saved by the backup of another store account is turned off',
    () async {
      await launch(saved: true);
      expect(store.pro, isFalse);
      expect(await savedAfterRestart(), isFalse);
    },
  );

  test('a store that does not answer leaves Pro as it was saved', () async {
    billing.offline = true;
    for (final saved in [true, false]) {
      final purchases = await launch(saved: saved);
      expect(store.pro, saved);
      expect(await purchases.reconcile(), Ownership.unknown);
      expect(store.pro, saved);
    }
  });

  test(
    'an answer from before a purchase does not turn Pro off again',
    () async {
      for (final success in [BillingEvent.bought, BillingEvent.changed]) {
        billing = FakeBilling();
        final purchases = await launch();
        final slow = billing.hold = Completer();
        final early = purchases.reconcile();
        billing
          ..hold = null
          ..owned = Ownership.owned
          ..say(success);
        await pumpEventQueue();
        expect(store.pro, isTrue);

        slow.complete();
        expect(await early, Ownership.owned);
        expect(store.pro, isTrue, reason: '$success');
      }
    },
  );

  test('the price is the store\'s, and missing when the store is not '
      'reached', () async {
    final purchases = await launch();
    expect(purchases.price, isNull);
    expect(purchases.unavailable, isFalse);

    billing.priceTag = '99.000 ₫';
    await purchases.loadPrice();
    expect(purchases.price, '99.000 ₫');

    // Loading again shows no old price.
    billing.hold = Completer();
    final loading = purchases.loadPrice();
    expect(purchases.price, isNull);
    expect(purchases.unavailable, isFalse);
    billing.hold!.complete();
    await loading;
    expect(purchases.price, '99.000 ₫');

    billing.hold = null;
    for (final change in [
      () => billing.offline = true,
      () => billing
        ..offline = false
        ..priceTag = null,
    ]) {
      change();
      await purchases.loadPrice();
      expect(purchases.price, isNull);
      expect(purchases.unavailable, isTrue);
    }
  });

  test('listeners hear about a purchase and its end', () async {
    final purchases = await launch();
    final busy = <bool>[];
    purchases.addListener(() => busy.add(purchases.busy));
    await purchases.buy(ProSource.shelf);
    expect(busy.first, isTrue);
    expect(busy.last, isFalse);
  });
}
