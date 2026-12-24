import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/app/result.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late Records records;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    records = (await Store.load()).records;
  });

  RoundResult finish(double seconds, int presses, [String key = 'rings.free']) {
    final (updated, result) = compareWithRecords(
      records,
      key,
      seconds: seconds,
      presses: presses,
    );
    records = updated;
    return result;
  }

  test('the first round sets both records without a new-record label', () {
    final result = finish(42.34, 31);
    expect(result.bestSeconds, 42.3);
    expect(result.bestPresses, 31);
    expect(result.newBestSeconds, isFalse);
    expect(result.newBestPresses, isFalse);
    expect(records.bestSeconds, {'rings.free': 42.3});
    expect(records.bestPresses, {'rings.free': 31});
  });

  for (final (name, seconds, presses, best, isNew) in [
    ('faster only', 40.0, 35, (40.0, 31), (true, false)),
    ('fewer presses only', 50.0, 20, (42.3, 20), (false, true)),
    ('better at both', 40.0, 20, (40.0, 20), (true, true)),
    ('worse at both', 50.0, 35, (42.3, 31), (false, false)),
    ('equal', 42.3, 31, (42.3, 31), (false, false)),
    ('faster by less than is shown', 42.26, 31, (42.3, 31), (false, false)),
  ]) {
    test('a round $name', () {
      finish(42.34, 31);
      final result = finish(seconds, presses);
      expect((result.bestSeconds, result.bestPresses), best);
      expect((result.newBestSeconds, result.newBestPresses), isNew);
      expect(records.bestSeconds['rings.free'], best.$1);
      expect(records.bestPresses['rings.free'], best.$2);
    });
  }

  test('each toy has its own records', () {
    finish(42.3, 31);
    final result = finish(90, 60, 'hoops.free');
    expect(result.newBestSeconds, isFalse);
    expect(records.bestSeconds, {'rings.free': 42.3, 'hoops.free': 90});
    expect(records.bestPresses, {'rings.free': 31, 'hoops.free': 60});
  });
}
