import 'dart:async';

import 'package:pocketwatertoys/services/purchases.dart';

/// A store that says what the test tells it to.
class FakeBilling implements Billing {
  final _events = StreamController<BillingEvent>.broadcast(sync: true);

  @override
  Stream<BillingEvent> get events => _events.stream;

  /// Every call throws, as without a network.
  bool offline = false;

  /// Null: the store does not sell Pro.
  String? priceTag = r'$3.99';

  /// As Google Play does, and the App Store does not.
  @override
  bool reportsPending = false;

  /// What the store answers to [ownership].
  Ownership owned = Ownership.none;

  /// How the next purchase goes. Null: the sheet does not open.
  BillingEvent? outcome = BillingEvent.bought;

  /// While set, answers wait for it.
  Completer<void>? hold;

  int asked = 0, synced = 0;

  /// The store reports [event] without being asked.
  void say(BillingEvent event) => _events.add(event);

  @override
  Future<String?> price() async {
    await hold?.future;
    if (offline) throw TimeoutException('price');
    return priceTag;
  }

  @override
  Future<void> buy() async {
    final outcome = this.outcome;
    if (offline || outcome == null) throw StateError('no purchase sheet');
    if (outcome == BillingEvent.bought) owned = Ownership.owned;
    say(outcome);
  }

  /// The answer is the one of the moment of asking, even when it waits.
  @override
  Future<Ownership> ownership({bool sync = false}) async {
    asked++;
    if (sync) synced++;
    final offline = this.offline, answer = owned;
    await hold?.future;
    if (offline) throw TimeoutException('ownership');
    return answer;
  }
}
