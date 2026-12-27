import 'package:flutter_test/flutter_test.dart';
import 'package:pocketwatertoys/app/daily.dart';

void main() {
  test('the streak counts the days in a row up to the day', () {
    int streak(int day, Map<String, Set<int>> done) => streakOn(day, done);

    expect(streak(20270110, {}), 0);
    expect(
      streak(20270110, {
        'rings': {20270108, 20270109, 20270110},
      }),
      3,
    );
    expect(
      streak(20270110, {
        'rings': {20270107, 20270109, 20270110},
      }),
      2,
      reason: 'the 8th was missed',
    );
  });

  test('either toy keeps the streak, and both on one day count once', () {
    expect(
      streakOn(20270110, {
        'rings': {20270108, 20270110},
        'hoops': {20270109, 20270110},
      }),
      3,
    );
  });

  test('a day that is not over yet does not break the streak', () {
    const done = {
      'rings': {20270108, 20270109},
    };
    expect(streakOn(20270110, done), 2);
    expect(streakOn(20270111, done), 0);
  });

  test('days after the day are left out', () {
    const done = {
      'rings': {20270109, 20270110, 20270111, 20270112},
    };
    expect(streakOn(20270110, done), 2);
    expect(streakOn(20270107, done), 0);
  });

  test('the streak goes on over the end of a month, a year and February', () {
    expect(
      streakOn(20270101, {
        'rings': {20261231, 20270101},
      }),
      2,
    );
    expect(
      streakOn(20270301, {
        'rings': {20270228, 20270301},
      }),
      2,
    );
    expect(
      streakOn(20280301, {
        'rings': {20280228, 20280301},
      }),
      1,
      reason: '2028 has a 29 February',
    );
  });

  test('a year in a row is counted whole, clock changes included', () {
    final days = {
      for (var i = 0; i < 365; i++)
        switch (DateTime.utc(2027, 1, 1 + i)) {
          final d => d.year * 10000 + d.month * 100 + d.day,
        },
    };
    expect(streakOn(20271231, {'hoops': days}), 365);
  });
}
