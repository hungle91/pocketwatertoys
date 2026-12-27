import 'dart:math' as math;

import '../l10n/app_localizations.dart';
import '../services/store.dart';
import 'challenges.dart';
import 'daily.dart';

enum MilestoneKind { rounds, stars, streak }

/// What a player reaches once to open something for good. Nothing is stored
/// about it: it follows from the progress and the finished days, which only
/// grow. So from 1.0 on a [count] never goes up, or it would lock again what
/// somebody has opened.
class Milestone {
  const Milestone(this.kind, this.count);

  final MilestoneKind kind;
  final int count;

  bool isReached(Store store) =>
      switch (kind) {
        MilestoneKind.rounds => store.progress.roundsDone,
        MilestoneKind.stars => totalStars(store.progress.stars),
        MilestoneKind.streak => longestStreak(store.daily.done),
      } >=
      count;

  /// What is still missing on [day]. For a streak these are the days from the
  /// one that stands now, not from the longest.
  int left(Store store, int day) => math.max(
    0,
    count -
        switch (kind) {
          MilestoneKind.rounds => store.progress.roundsDone,
          MilestoneKind.stars => totalStars(store.progress.stars),
          MilestoneKind.streak => streakOn(day, store.daily.done),
        },
  );

  /// [left] in words.
  String leftText(AppLocalizations l10n, Store store, int day) {
    final left = this.left(store, day);
    return switch (kind) {
      MilestoneKind.rounds => l10n.roundsLeft(left),
      MilestoneKind.stars => l10n.starsLeft(left),
      MilestoneKind.streak => l10n.daysLeft(left),
    };
  }
}
