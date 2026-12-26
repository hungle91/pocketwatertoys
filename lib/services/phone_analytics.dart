import 'package:firebase_analytics/firebase_analytics.dart';

import 'analytics.dart';

/// Firebase Analytics. Every call throws when Firebase did not start.
class PhoneAnalytics implements AnalyticsSdk {
  FirebaseAnalytics get _firebase => FirebaseAnalytics.instance;

  // UMP makes this call of Firebase too, and can grant what has to do with ads.
  @override
  Future<void> setConsent(bool statistics) => _firebase.setConsent(
    analyticsStorageConsentGranted: statistics,
    adStorageConsentGranted: false,
    adUserDataConsentGranted: false,
    adPersonalizationSignalsConsentGranted: false,
  );

  @override
  Future<void> setEnabled(bool enabled) =>
      _firebase.setAnalyticsCollectionEnabled(enabled);

  @override
  Future<void> reset() => _firebase.resetAnalyticsData();

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) =>
      _firebase.logEvent(name: name, parameters: parameters);
}
