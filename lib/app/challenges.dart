import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Feedback;

import '../game/challenges.dart';
import '../game/tank_config.dart';
import '../game/tank_game.dart';
import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'tank_view.dart';

String challengeRoute(Challenge challenge) => '/challenges/${challenge.id}';

/// [stars] with those of a finished round on the challenge [id]. They only
/// ever grow.
Map<String, int> earnStars(Map<String, int> stars, String id, int earned) => {
  ...stars,
  id: math.max(earned, stars[id] ?? 0),
};

/// The stars earned on the challenges [of]. Those of a challenge that is gone
/// do not count.
int totalStars(Map<String, int> stars, {List<Challenge> of = challenges}) =>
    of.fold(0, (sum, c) => sum + (stars[c.id] ?? 0));

/// The rule of [challenge] as an instruction.
String ruleText(AppLocalizations l10n, Challenge challenge) {
  final tank = challenge.tank;
  return switch (challenge.rule) {
    Rule.color => switch (tank.toy) {
      Toy.rings => l10n.challengeColorRings,
      Toy.hoops => l10n.challengeColorHoops,
      Toy.fishing ||
      Toy.coins => throw UnsupportedError('no challenge of ${tank.toy}'),
    },
    Rule.pressLimit => l10n.challengePressLimit(tank.pressLimit!),
    Rule.balance => l10n.challengeBalance(tank.balance!),
    Rule.narrow => l10n.challengeNarrow(tank.pressLimit!),
  };
}

/// The name of [rule], and its icon.
(String, IconData) ruleName(AppLocalizations l10n, Rule rule) => switch (rule) {
  Rule.color => (l10n.ruleColor, Icons.category),
  Rule.pressLimit => (l10n.rulePressLimit, Icons.touch_app),
  Rule.balance => (l10n.ruleBalance, Icons.balance),
  Rule.narrow => (l10n.ruleNarrow, Icons.close_fullscreen),
};

/// The challenges of [toy] in order. The first one is number 1.
List<Challenge> challengesOf(Toy toy) => [
  for (final challenge in challenges)
    if (challenge.tank.toy == toy) challenge,
];

/// The stars of one challenge, told apart by their shape.
class Stars extends StatelessWidget {
  const Stars(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < Challenge.maxStars; i++)
        Icon(
          i < count ? Icons.star : Icons.star_border,
          size: ChallengeTokens.star,
          color: AppColors.ink,
        ),
    ],
  );
}

/// The rule and the goal of a round, until its first press.
class RuleCard extends StatelessWidget {
  const RuleCard(this.game, this.challenge, {super.key});

  final TankGame game;
  final Challenge challenge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const most = Challenge.maxStars;
    return ValueListenableBuilder(
      valueListenable: game.tally,
      builder: (_, tally, _) => tally.presses > 0
          ? const SizedBox.shrink()
          : HintCard(
              color: AppColors.action,
              reduceMotion: game.reduceMotion,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: Space.xs,
                children: [
                  Text(
                    ruleText(l10n, challenge),
                    textAlign: TextAlign.center,
                    style: AppText.heading.copyWith(color: AppColors.card),
                  ),
                  Text(
                    l10n.challengeGoal('★' * most, challenge.goal),
                    textAlign: TextAlign.center,
                    semanticsLabel: l10n.challengeGoal(
                      l10n.starsOf(most, most),
                      challenge.goal,
                    ),
                    style: AppText.label.copyWith(color: AppColors.card),
                  ),
                ],
              ),
            ),
    );
  }
}

/// In the play bar: the stars that the round can still earn, and its presses
/// out of those that keep them.
class ChallengeTally extends StatelessWidget {
  const ChallengeTally(this.game, this.challenge, {super.key});

  final TankGame game;
  final Challenge challenge;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: game.tally,
      builder: (_, tally, _) {
        final (:presses, :broken) = tally;
        final stars = challenge.stars(presses: presses, broken: broken);
        final most = challenge.pressTarget(presses: presses, broken: broken);
        return Row(
          children: [
            const SizedBox(width: Space.md),
            Semantics(
              container: true,
              liveRegion: true,
              label: l10n.starsOf(stars, Challenge.maxStars),
              child: Stars(stars),
            ),
            if (most != null) ...[
              const SizedBox(width: Space.md),
              const Icon(
                Icons.touch_app,
                size: ChallengeTokens.pressIcon,
                color: AppColors.ink,
              ),
              const SizedBox(width: Space.xs),
              Text(
                '$presses / $most',
                semanticsLabel: l10n.pressesOf(presses, most),
                style: AppText.label.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The stars earned on the challenges [of], such as "12 / 48". Stars stored
/// under an id that is not among them do not count.
class StarCount extends StatelessWidget {
  const StarCount({super.key, required this.of, required this.stars});

  final List<Challenge> of;
  final Map<String, int> stars;

  @override
  Widget build(BuildContext context) {
    final earned = totalStars(stars, of: of);
    final total = of.length * Challenge.maxStars;
    return Text(
      '$earned / $total',
      semanticsLabel: AppLocalizations.of(context).starsOf(earned, total),
      style: AppText.label,
    );
  }
}

/// Every challenge, by toy. None is locked.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({
    super.key,
    required this.store,
    required this.feedback,
  });

  final Store store;
  final Feedback feedback;

  Widget _tile(
    BuildContext context,
    Challenge challenge,
    int number,
    String toy,
  ) {
    final l10n = AppLocalizations.of(context);
    final (rule, icon) = ruleName(l10n, challenge.rule);
    final stars = store.progress.stars[challenge.id] ?? 0;
    return Semantics(
      button: true,
      label: l10n.challengeOf(number, toy, rule, stars),
      child: GestureDetector(
        onTap: () {
          feedback.tap();
          Navigator.of(context).pushNamed(challengeRoute(challenge));
        },
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.xs,
            vertical: Space.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(Radii.md),
            boxShadow: Shadows.sm,
          ),
          child: ExcludeSemantics(
            child: Column(
              spacing: Space.xs,
              children: [
                Text('$number', style: AppText.heading),
                Icon(
                  icon,
                  size: ChallengeTokens.ruleIcon,
                  color: AppColors.ink,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      rule,
                      textAlign: TextAlign.center,
                      style: AppText.caption.copyWith(
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ),
                ),
                Stars(stars),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _group(BuildContext context, Toy toy, String name) {
    final ofToy = challengesOf(toy);
    const columns = ChallengeTokens.columns;
    return Column(
      spacing: Space.sm,
      children: [
        MergeSemantics(
          child: Row(
            spacing: Space.xs,
            children: [
              Expanded(child: Text(name, style: AppText.heading)),
              const Icon(
                Icons.star,
                size: ChallengeTokens.star,
                color: AppColors.ink,
              ),
              StarCount(of: ofToy, stars: store.progress.stars),
            ],
          ),
        ),
        for (var first = 0; first < ofToy.length; first += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.sm,
              children: [
                for (var i = first; i < first + columns; i++)
                  Expanded(
                    child: i < ofToy.length
                        ? _tile(context, ofToy[i], i + 1, name)
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.wall,
        leading: IconButton(
          tooltip: l10n.backToShelf,
          icon: const Icon(Icons.arrow_back, color: AppColors.ink),
          onPressed: () {
            feedback.tap();
            Navigator.of(context).pop();
          },
        ),
        title: Text(l10n.challenges, style: AppText.title),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
              spacing: Space.xl,
              children: [
                _group(context, Toy.rings, l10n.toyRings),
                _group(context, Toy.hoops, l10n.toyHoops),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
