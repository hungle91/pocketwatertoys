import 'package:pocketwatertoys/services/analytics.dart';

/// Firebase as the test sees it. Like the SDK, it keeps whether it collects
/// from one launch to the next and drops events while it does not.
class FakeAnalytics implements AnalyticsSdk {
  /// Off in a fresh install, as the native flags say.
  bool enabled = false;

  /// What the app last said about the consent to statistics.
  bool? consent;

  bool fail = false;
  int resets = 0;
  final events = <(String, Map<String, Object>)>[];

  List<String> get names => [for (final (name, _) in events) name];

  /// Each event with its parameters.
  List<String> get lines => [for (final (name, p) in events) '$name $p'];

  void _check() {
    if (fail) throw StateError('no Firebase');
  }

  @override
  Future<void> setConsent(bool statistics) async {
    _check();
    consent = statistics;
  }

  @override
  Future<void> setEnabled(bool enabled) async {
    _check();
    this.enabled = enabled;
  }

  @override
  Future<void> reset() async {
    _check();
    resets++;
  }

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {
    _check();
    if (enabled) events.add((name, parameters));
  }
}
