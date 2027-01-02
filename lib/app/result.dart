import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../game/challenges.dart';
import '../game/medals.dart';
import '../game/tank_config.dart';
import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../theme/backdrops.dart';
import '../theme/decors.dart';
import '../theme/skins.dart';
import '../theme/stickers.dart';
import '../theme/tokens.dart';
import 'album.dart';
import 'backdrops.dart';
import 'challenges.dart';
import 'clay.dart';
import 'decors.dart';
import 'medals.dart';
import 'skins.dart';

/// A finished round next to the best values, which already include it.
typedef RoundResult = ({
  double seconds,
  int presses,
  double bestSeconds,
  int bestPresses,
  bool newBestSeconds,
  bool newBestPresses,
});

/// Compares a finished round with the records under [key] and returns the
/// records to store. The first round has nothing to beat, so it is not a new
/// record.
(Records, RoundResult) compareWithRecords(
  Records records,
  String key, {
  required double seconds,
  required int presses,
}) {
  // As shown on the card, so that "42.3" cannot beat "42.3".
  final shown = (seconds * 10).round() / 10;
  final oldSeconds = records.bestSeconds[key];
  final oldPresses = records.bestPresses[key];
  final bestSeconds = math.min(shown, oldSeconds ?? shown);
  final bestPresses = math.min(presses, oldPresses ?? presses);
  return (
    records.copyWith(
      bestSeconds: {...records.bestSeconds, key: bestSeconds},
      bestPresses: {...records.bestPresses, key: bestPresses},
    ),
    (
      seconds: shown,
      presses: presses,
      bestSeconds: bestSeconds,
      bestPresses: bestPresses,
      newBestSeconds: oldSeconds != null && shown < oldSeconds,
      newBestPresses: oldPresses != null && presses < oldPresses,
    ),
  );
}

/// The skins, the backdrops and the decors that milestones have opened, and the
/// stickers.
Set<Enum> openLooks(Store store) => {
  for (final MapEntry(key: skin, value: milestone) in skinMilestones.entries)
    if (milestone.isReached(store)) skin,
  ...Backdrop.values.where((backdrop) => isBackdropOpen(backdrop, store)),
  ...Decor.values.where((decor) => isDecorOpen(decor, store)),
  ...stickersOf(store),
};

String _openedText(AppLocalizations l10n, Enum look) => switch (look) {
  Skin() => l10n.skinOpened(skinName(l10n, look)),
  Backdrop() => l10n.backdropOpened(backdropName(l10n, look)),
  Decor() => l10n.decorOpened(decorName(l10n, look)),
  Sticker() => l10n.stickerOpened(l10n.stickerName(look.name)),
  _ => throw ArgumentError.value(look),
};

/// Plays [motion] once, when the turn of line [line] of the card comes. Line 1
/// follows the card itself.
class _Turn extends StatelessWidget {
  const _Turn(
    this.line, {
    required this.motion,
    required this.builder,
    required this.child,
  });

  final int line;
  final (Duration, Curve) motion;
  final ValueWidgetBuilder<double> builder;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (duration, curve) = motion;
    final wait = Motion.line * line, all = wait + duration;
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: all,
      curve: Interval(
        wait.inMilliseconds / all.inMilliseconds,
        1,
        curve: curve,
      ),
      builder: builder,
      child: child,
    );
  }
}

class ResultCard extends StatelessWidget {
  const ResultCard(
    this.result, {
    super.key,
    required this.mode,
    this.streak,
    this.ruled,
    this.medal,
    this.opened = const {},
    required this.reduceMotion,
    required this.onShare,
    required this.onAgain,
    required this.onLeave,
  });

  final RoundResult result;

  /// Only free play shows records, and in the other modes there may be nothing
  /// in place of them.
  final Mode mode;

  /// Only after the daily tank of today.
  final int? streak;

  /// Shown in place of the records, which a tank with a rule does not have: the
  /// tank and the stars of this round.
  final (RuledTank, int stars)? ruled;

  /// What the presses of a round of free play have earned, if anything.
  final Medal? medal;

  /// What this round has opened, of [openLooks].
  final Set<Enum> opened;
  final bool reduceMotion;

  /// Called with the place of the button on the screen.
  final ValueChanged<Rect> onShare;
  final VoidCallback onAgain, onLeave;

  static const _digits = [FontFeature.tabularFigures()];

  /// [child] as line [line], which has its place on the card from the start and
  /// is read out before it is seen.
  Widget _line(int line, Widget child) => _Turn(
    line,
    motion: Motion.base,
    builder: (_, opacity, child) =>
        Opacity(opacity: opacity, alwaysIncludeSemantics: true, child: child),
    child: child,
  );

  /// A new record, an earned star or the medal, on line [line].
  Widget _pop(int line, Widget child) => reduceMotion
      ? child
      : _Turn(
          line,
          motion: Motion.pop,
          builder: (_, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: child,
        );

  Widget _best(int line, String text, String? badge) => _line(
    line,
    Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Space.sm,
      children: [
        Text(
          text,
          style: AppText.caption.copyWith(
            color: AppColors.inkMuted,
            fontFeatures: _digits,
          ),
        ),
        if (badge != null)
          _pop(
            line,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              decoration: BoxDecoration(
                color: AppColors.success,
                borderRadius: BorderRadius.circular(Radii.full),
              ),
              child: Text(
                badge,
                style: AppText.caption.copyWith(color: AppColors.card),
              ),
            ),
          ),
      ],
    ),
  );

  /// One of the three stars, with what it takes.
  Widget _starLine(
    int line,
    AppLocalizations l10n,
    String condition, {
    required bool earned,
  }) => _line(
    line,
    MergeSemantics(
      child: Row(
        spacing: Space.sm,
        children: [
          if (earned)
            _pop(line, _star(Icons.star))
          else
            _star(Icons.star_border),
          Expanded(child: Text(condition, style: AppText.label)),
          Icon(
            earned ? Icons.check : Icons.close,
            size: ChallengeTokens.lineIcon,
            color: earned ? AppColors.success : AppColors.inkMuted,
            semanticLabel: earned ? l10n.starEarned : l10n.starMissed,
          ),
        ],
      ),
    ),
  );

  static Widget _star(IconData icon) =>
      Icon(icon, size: ChallengeTokens.lineIcon, color: AppColors.ink);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    var line = 0;
    return DoneCard(
      title: l10n.resultTitle,
      corner: Builder(
        builder: (context) => ClayIconButton(
          tooltip: l10n.shareResult,
          icon: Icons.share,
          color: AppColors.cardSky,
          reduceMotion: reduceMotion,
          onPressed: () {
            final box = context.findRenderObject()! as RenderBox;
            onShare(box.localToGlobal(Offset.zero) & box.size);
          },
        ),
      ),
      details: [
        const SizedBox(height: Space.xs),
        _line(
          ++line,
          Text(
            l10n.resultStats(result.seconds, result.presses),
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(fontFeatures: _digits),
          ),
        ),
        const SizedBox(height: Space.sm),
        if (medal case final medal?) ...[
          _line(
            ++line,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: Space.sm,
              children: [
                _pop(line, MedalMark(medal, width: MedalTokens.line)),
                Flexible(
                  child: Text(medalName(l10n, medal), style: AppText.label),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.sm),
        ],
        if (ruled case (final ruled, final stars)?)
          Column(
            spacing: Space.xs,
            children: [
              for (final (i, condition) in [
                l10n.starForFinish,
                ruleText(l10n, ruled),
                l10n.starForGoal(ruled.goal),
              ].indexed)
                _starLine(++line, l10n, condition, earned: i < stars),
            ],
          )
        else if (mode == Mode.free) ...[
          _best(
            ++line,
            l10n.resultBestSeconds(result.bestSeconds),
            result.newBestSeconds ? l10n.newRecord : null,
          ),
          const SizedBox(height: Space.xs),
          _best(
            ++line,
            l10n.resultBestPresses(result.bestPresses),
            result.newBestPresses ? l10n.newRecord : null,
          ),
        ],
        for (final text in [
          if (streak case final streak?) l10n.streak(streak),
          for (final look in opened) _openedText(l10n, look),
        ]) ...[
          const SizedBox(height: Space.xs),
          _line(
            ++line,
            Text(text, textAlign: TextAlign.center, style: AppText.label),
          ),
        ],
      ],
      playLabel: l10n.playAgain,
      onPlay: onAgain,
      leaveLabel: switch (mode) {
        Mode.free || Mode.daily => null,
        Mode.challenge => l10n.toChallenges,
        Mode.lab => l10n.backToLab,
        Mode.archive => l10n.backToArchive,
      },
      onLeave: onLeave,
    );
  }
}

/// Floats over the tank when there is nothing left to do in it.
class DoneCard extends StatelessWidget {
  const DoneCard({
    super.key,
    required this.title,
    this.corner,
    this.details = const [],
    required this.playLabel,
    required this.onPlay,
    this.leaveLabel,
    required this.onLeave,
  });

  final String title, playLabel;

  /// A button of [touchMin], beside the title.
  final Widget? corner;

  /// Null when leaving leads to the shelf.
  final String? leaveLabel;
  final List<Widget> details;
  final VoidCallback onPlay, onLeave;

  @override
  Widget build(BuildContext context) {
    final (duration, curve) = Motion.base;
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: curve,
      builder: (_, opacity, card) => Opacity(opacity: opacity, child: card),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        child: DecoratedBox(
          decoration: clayDecoration(AppColors.card, radius: Radii.lg),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.all(Space.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      // On both sides, so that the title stays in the middle.
                      padding: EdgeInsets.symmetric(
                        horizontal: corner == null
                            ? 0
                            : Space.sm + touchMin - Space.xl,
                      ),
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: AppText.title,
                      ),
                    ),
                    // Large text on a small screen: the buttons stay in view.
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: details,
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: Space.md,
                      children: [
                        FilledButton(onPressed: onPlay, child: Text(playLabel)),
                        OutlinedButton(
                          clipBehavior: Clip.none,
                          onPressed: onLeave,
                          child: Text(
                            leaveLabel ?? AppLocalizations.of(context).toShelf,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (corner case final corner?)
                PositionedDirectional(
                  top: Space.sm,
                  end: Space.sm,
                  child: corner,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
