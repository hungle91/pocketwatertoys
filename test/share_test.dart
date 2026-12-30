import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketwatertoys/app/result.dart';
import 'package:pocketwatertoys/app/share.dart';
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/l10n/app_localizations.dart';

RoundResult result({bool newSeconds = false, bool newPresses = false}) => (
  seconds: 42.3,
  presses: 31,
  bestSeconds: 40.1,
  bestPresses: 30,
  newBestSeconds: newSeconds,
  newBestPresses: newPresses,
);

void main() {
  setUpAll(initializeDateFormatting);

  /// What the picture says in [language].
  Future<List<String>> lines(
    String language,
    Toy toy,
    RoundResult result, {
    int? day,
    int? streak,
    (Challenge, int)? challenge,
    bool lab = false,
  }) async {
    final locale = Locale(language);
    return [
      for (final (text, _) in shareLines(
        lookupAppLocalizations(locale),
        await GlobalMaterialLocalizations.delegate.load(locale),
        toy,
        result,
        day: day,
        streak: streak,
        challenge: challenge,
        lab: lab,
      ))
        text,
    ];
  }

  test('free play: the toy, and a new record only when there is one', () async {
    expect(await lines('en', Toy.rings, result()), [
      'Pocket Water Toys',
      'Ring Toss',
      '42.3 s · 31 pumps',
    ]);
    expect(await lines('vi', Toy.fishing, result()), [
      'Pocket Water Toys',
      'Câu cá',
      '42,3 giây · 31 lần bơm',
    ]);
    expect(await lines('vi', Toy.coins, result()), [
      'Pocket Water Toys',
      'Thả xu',
      '42,3 giây · 31 lần bơm',
    ]);
    for (final record in [result(newSeconds: true), result(newPresses: true)]) {
      expect(await lines('vi', Toy.hoops, record), [
        'Pocket Water Toys',
        'Bóng rổ nước · Kỷ lục mới',
        '42,3 giây · 31 lần bơm',
      ]);
    }
  });

  test('a tank of Tank Lab says that it is one', () async {
    expect(await lines('vi', Toy.rings, result(), lab: true), [
      'Pocket Water Toys',
      'Ném vòng · Tank Lab',
      '42,3 giây · 31 lần bơm',
    ]);
  });

  test('a daily tank: its date in full and the streak', () async {
    expect(await lines('vi', Toy.rings, result(), day: 20261227, streak: 5), [
      'Pocket Water Toys',
      'Ném vòng · 27/12/2026',
      'Chuỗi 5 ngày',
      '42,3 giây · 31 lần bơm',
    ]);
  });

  test('a tank of a day gone by: its date and no streak', () async {
    expect(await lines('vi', Toy.hoops, result(), day: 20270203), [
      'Pocket Water Toys',
      'Bóng rổ nước · 3/2/2027',
      '42,3 giây · 31 lần bơm',
    ]);
  });

  test(
    'a challenge: its number, its rule and the stars of the round',
    () async {
      // The third challenge of Water Hoops, whatever its rule is.
      final third = challenges
          .where((c) => c.tank.toy == Toy.hoops)
          .toList()[2];
      final said = await lines(
        'en',
        Toy.hoops,
        result(),
        challenge: (third, 2),
      );
      expect(said, hasLength(4));
      expect(said[1], 'Water Hoops · Challenge 3');
      expect(said[2], endsWith(' · ★★☆'));
      expect(
        said[2].split(' · ').first,
        isIn([
          'Matching colors',
          'Limited pumps',
          'Keep the balance',
          'Narrow rims',
        ]),
      );
    },
  );
}
