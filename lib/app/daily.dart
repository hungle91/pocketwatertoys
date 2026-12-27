import '../game/daily.dart';

/// The days in a row, up to [day], on which the daily tank of at least one toy
/// was finished. [done] has the days by toy name. While [day] itself is not
/// done, the streak up to the day before still stands.
int streakOn(int day, Map<String, Set<int>> done) {
  final days = {for (final ofToy in done.values) ...ofToy};
  var last = days.contains(day) ? day : _dayBefore(day);
  var streak = 0;
  while (days.contains(last)) {
    streak++;
    last = _dayBefore(last);
  }
  return streak;
}

/// Counted at noon, which no change of the clocks skips.
int _dayBefore(int day) =>
    dayKey(DateTime(day ~/ 10000, day ~/ 100 % 100, day % 100 - 1, 12));
