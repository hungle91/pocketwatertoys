import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../theme/tokens.dart';
import 'purchases.dart';

const _pro = 'pro_lifetime';

/// The App Store or Google Play, through the `in_app_purchase` plugins.
///
/// The two stores differ in what can be believed. On iOS a refund arrives as
/// one more "purchased" event, so every event only says that something
/// changed, and the entitlements tell what. Google Play sends nothing for a
/// refund, and the plugin hides the response code of a failed query, which is
/// read here from the billing client itself.
class PhoneBilling implements Billing {
  final _plugin = InAppPurchase.instance;
  final _ios = defaultTargetPlatform == TargetPlatform.iOS;
  ProductDetails? _product;

  @override
  bool get reportsPending => !_ios;

  @override
  late final Stream<BillingEvent> events = _plugin.purchaseStream.expand(
    (purchases) => purchases.map(_event).nonNulls,
  );

  BillingEvent? _event(PurchaseDetails purchase) {
    final mine = purchase.productID == _pro;
    switch (purchase.status) {
      case PurchaseStatus.purchased when mine && _ios:
        return BillingEvent.changed;
      case PurchaseStatus.purchased when mine:
        _acknowledge(
          (purchase as GooglePlayPurchaseDetails).billingClientPurchase,
        );
        return BillingEvent.bought;
      case PurchaseStatus.pending when mine:
        return BillingEvent.pending;
      // Google Play names no product when nothing was bought.
      case PurchaseStatus.canceled:
        return BillingEvent.canceled;
      case PurchaseStatus.error:
        return BillingEvent.failed;
      default:
        return null;
    }
  }

  @override
  Future<String?> price() async {
    final response = await _plugin
        .queryProductDetails({_pro})
        .timeout(BillingTokens.answerWithin);
    _product = response.productDetails.firstOrNull;
    return _product?.price;
  }

  @override
  Future<void> buy() async {
    final product = _product;
    if (product == null) throw StateError('no price yet');
    final launch = _plugin.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    // On iOS this lasts as long as the player takes with the sheet.
    final launched = await (_ios
        ? launch
        : launch.timeout(BillingTokens.answerWithin));
    if (!launched) throw StateError('the purchase sheet did not open');
  }

  @override
  Future<Ownership> ownership({bool sync = false}) =>
      _ios ? _appStore(sync) : _googlePlay();

  Future<Ownership> _appStore(bool sync) async {
    // Shows the sign-in sheet of the App Store, so no time limit.
    if (sync) await AppStore().sync();
    final owned = await SK2Transaction.currentEntitlements().timeout(
      BillingTokens.answerWithin,
    );
    _finish();
    return owned.any((transaction) => transaction.productId == _pro)
        ? Ownership.owned
        : Ownership.none;
  }

  /// An unfinished transaction blocks the next purchase. The plugin's own
  /// `completePurchase` throws on the id 0 that Xcode's test store uses.
  Future<void> _finish() async {
    try {
      for (final transaction in await SK2Transaction.unfinishedTransactions()) {
        if (transaction.productId == _pro) {
          await SK2Transaction.finish(int.parse(transaction.id));
        }
      }
    } catch (e) {
      debugPrint('PhoneBilling: cannot finish a transaction: $e');
    }
  }

  BillingClientManager get _manager {
    final play = InAppPurchasePlatform.instance as InAppPurchaseAndroidPlatform;
    // ignore: invalid_use_of_visible_for_testing_member
    return play.billingClientManager;
  }

  Future<Ownership> _googlePlay() async {
    final result = await _manager
        .runWithClient((client) => client.queryPurchases(ProductType.inapp))
        .timeout(BillingTokens.answerWithin);
    if (result.billingResult.responseCode != BillingResponse.ok) {
      return Ownership.unknown;
    }
    var answer = Ownership.none;
    for (final purchase in result.purchasesList) {
      if (!purchase.products.contains(_pro)) continue;
      if (purchase.purchaseState == PurchaseStateWrapper.purchased) {
        _acknowledge(purchase);
        return Ownership.owned;
      }
      if (purchase.purchaseState == PurchaseStateWrapper.pending) {
        answer = Ownership.pending;
      }
    }
    return answer;
  }

  /// Google Play refunds a purchase that is not acknowledged within 3 days.
  /// A failure is tried again with the next question to the store.
  Future<void> _acknowledge(PurchaseWrapper purchase) async {
    if (purchase.isAcknowledged) return;
    try {
      final result = await _manager.runWithClient(
        (client) => client.acknowledgePurchase(purchase.purchaseToken),
      );
      if (result.responseCode != BillingResponse.ok) {
        debugPrint('PhoneBilling: not acknowledged: ${result.responseCode}');
      }
    } catch (e) {
      debugPrint('PhoneBilling: cannot acknowledge: $e');
    }
  }
}
