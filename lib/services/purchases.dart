import 'dart:async';

import 'package:flutter/foundation.dart';

import 'analytics.dart';
import 'store.dart';

/// What the store says about Pro for the store account on this phone.
enum Ownership {
  owned,

  /// Bought, but the payment still waits for approval.
  pending,
  none,

  /// The store gave no answer.
  unknown,
}

/// What the store reports without being asked.
enum BillingEvent {
  /// Pro was bought just now.
  bought,

  /// Something about Pro may have changed; [Billing.ownership] tells what.
  changed,
  pending,
  canceled,
  failed,
}

/// The store of the phone. A call that throws has got no answer.
abstract interface class Billing {
  /// How a purchase went, and changes made outside the app.
  Stream<BillingEvent> get events;

  /// Whether [ownership] still tells of a purchase that waits for approval
  /// after a restart.
  bool get reportsPending;

  /// The price of Pro as the store writes it, or null when the store does not
  /// sell it.
  Future<String?> price();

  /// Opens the purchase sheet of the store. How it went arrives on [events].
  Future<void> buy();

  /// With [sync] the store account is read again first, which can ask the
  /// player to sign in.
  Future<Ownership> ownership({bool sync = false});
}

enum BuyResult {
  bought,
  pending,
  canceled,
  failed,

  /// It failed, and the store account turned out to own Pro.
  restored,
}

/// Buys and restores Pro, and is the only writer of `store.pro`. The store is
/// asked at launch, at the start of every session and after each of its
/// events: "owned" turns Pro on, "not owned" turns it off, and no answer
/// leaves it as it was saved.
class Purchases extends ChangeNotifier {
  Purchases(this._store, this._billing, this._analytics) {
    _billing.events.listen(_onEvent);
    reconcile();
  }

  final Store _store;
  final Billing _billing;
  final Analytics _analytics;

  /// Where the purchase under way was started from.
  ProSource? _source;

  /// Null while it loads and when [unavailable].
  String? get price => _price;
  String? _price;

  /// The store could not tell the price.
  bool get unavailable => _unavailable;
  bool _unavailable = false;

  /// A purchase waits for approval. Not saved: iOS cannot tell after a
  /// restart.
  bool get pending => _pending;
  bool _pending = false;

  /// A purchase or a restore is under way.
  bool get busy => _busy;
  bool _busy = false;

  /// Purchases that went through so far.
  int _bought = 0;
  Completer<BuyResult>? _buying;

  /// Says nothing until the answer is in, as the Pro page calls this while it
  /// is being built.
  Future<void> loadPrice() async {
    _price = null;
    _unavailable = false;
    String? price;
    try {
      price = await _billing.price();
    } catch (e) {
      debugPrint('Purchases: no price: $e');
    }
    _price = price;
    _unavailable = price == null;
    notifyListeners();
  }

  void pageOpened(ProSource source) {
    if (!_store.pro) _analytics.proViewed(source);
  }

  /// Completes when the store has said how the purchase went.
  Future<BuyResult> buy(ProSource source) async {
    _source = source;
    final buying = _buying = Completer();
    _setBusy(true);
    try {
      await _billing.buy();
    } catch (e) {
      debugPrint('Purchases: cannot buy: $e');
      await _onEvent(BillingEvent.failed);
    }
    _setBusy(false);
    return buying.future;
  }

  Future<Ownership> restore() async {
    _setBusy(true);
    final answer = await reconcile(sync: true);
    _setBusy(false);
    return answer;
  }

  /// Asks the store and follows its answer.
  Future<Ownership> reconcile({bool sync = false}) async {
    final bought = _bought;
    var answer = Ownership.unknown;
    try {
      answer = await _billing.ownership(sync: sync);
    } catch (e) {
      debugPrint('Purchases: the store did not answer: $e');
    }
    // An answer from before a purchase would turn Pro off again.
    if (bought != _bought) return Ownership.owned;
    if (answer == Ownership.unknown) return answer;
    _pending = answer == Ownership.pending;
    _setPro(answer == Ownership.owned);
    if (answer == Ownership.owned) {
      // Approved while the app was closed, or not looking.
      if (_store.proSource case final saved?) _sold(_source?.name ?? saved);
    } else if (answer == Ownership.none && _billing.reportsPending) {
      // Declined or expired.
      if (_store.proSource != null) _store.proSource = null;
    }
    notifyListeners();
    return answer;
  }

  Future<void> _onEvent(BillingEvent event) async {
    switch (event) {
      case BillingEvent.bought:
        _own();
        _end(BuyResult.bought);
      case BillingEvent.pending:
        _pending = true;
        _waits();
        _end(BuyResult.pending);
      case BillingEvent.canceled:
        _end(BuyResult.canceled);
      case BillingEvent.changed:
        switch (await reconcile()) {
          case Ownership.owned:
            _own();
            _end(BuyResult.bought);
          case Ownership.pending:
            _waits();
            _end(BuyResult.pending);
          // Also a purchase that the store could not verify.
          case Ownership.none || Ownership.unknown:
            _end(BuyResult.failed);
        }
      case BillingEvent.failed:
        final owned = await reconcile() == Ownership.owned;
        _end(owned ? BuyResult.restored : BuyResult.failed);
    }
    notifyListeners();
  }

  void _own() {
    _bought++;
    _pending = false;
    _setPro(true);
    _sold(_source?.name ?? _store.proSource);
  }

  /// The purchase under way waits for approval, maybe past this launch.
  void _waits() {
    if (_source case final source?) _store.proSource = source.name;
  }

  /// A purchase made in this app went through: reported once. Nothing is
  /// reported for a restore, which was started nowhere.
  void _sold(String? name) {
    final source = ProSource.values.asNameMap()[name];
    if (source == null) return;
    _source = null;
    if (_store.proSource != null) _store.proSource = null;
    _analytics.proPurchased(source);
  }

  void _end(BuyResult result) {
    _source = null;
    _buying?.complete(result);
    _buying = null;
  }

  void _setPro(bool owned) {
    if (_store.pro != owned) _store.pro = owned;
  }

  void _setBusy(bool busy) {
    _busy = busy;
    notifyListeners();
  }
}
