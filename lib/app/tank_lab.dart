import 'package:material_ui/material_ui.dart' hide Feedback;

import '../game/lab.dart';
import '../game/tank_config.dart';
import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'clay.dart';
import 'skins.dart';
import 'tank_view.dart';

String labRoute(Toy toy) => '/${Mode.lab.keyOf(toy)}';

/// Below [labRoute], so that Back leads there, also when the app opens on it.
String labPlayRoute(Toy toy) => '${labRoute(toy)}/play';

/// What is set for [toy]: always something that gives a valid tank.
LabSetup labSetupOf(Toy toy, Store store) {
  final saved = store.settings.lab[toy.name];
  final water = LabWater.values.asNameMap()[saved?.water];
  if (saved == null || water == null) return freeLab(toy);
  final (water: _, :pieces, :targets) = saved;
  return fitLab(toy, (water: water, pieces: pieces, targets: targets)) ??
      freeLab(toy);
}

/// Leads from a toy on the shelf to its Tank Lab. Without Pro it says so.
class LabButton extends StatelessWidget {
  const LabButton({
    super.key,
    required this.toyName,
    required this.pro,
    required this.reduceMotion,
    required this.onPressed,
  });

  final String toyName;
  final bool pro, reduceMotion;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: l10n.tankLabOf(toyName),
      style:
          clayButton(
            pro ? AppColors.card : AppColors.pro,
            AppColors.ink,
            reduceMotion: (_) => reduceMotion,
          ).copyWith(
            minimumSize: const WidgetStatePropertyAll(Size.zero),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.all(LabTokens.buttonPadding),
            ),
          ),
      onPressed: onPressed,
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.science,
            size: LabTokens.buttonIcon,
            color: AppColors.ink,
          ),
          if (!pro) const ProBadge(),
        ],
      ),
    );
  }
}

/// Where an owner of Pro sets up a tank of [toy]. Every change is kept at once.
class LabScreen extends StatelessWidget {
  const LabScreen(
    this.toy, {
    super.key,
    required this.store,
    required this.feedback,
  });

  final Toy toy;
  final Store store;
  final Feedback feedback;

  void _set(LabSetup setup) {
    feedback.tap();
    final (:water, :pieces, :targets) = setup;
    store.settings = store.settings.copyWith(
      lab: {
        ...store.settings.lab,
        toy.name: (water: water.name, pieces: pieces, targets: targets),
      },
    );
  }

  /// How many of [what] there are, between a minus and a plus. [at] is the
  /// setup with another number of them.
  Widget _count(
    BuildContext context,
    AppLocalizations l10n,
    String what,
    int count,
    LabSetup now,
    LabSetup Function(int count) at,
  ) {
    Widget button(IconData icon, String name, int next) {
      final setup = fitLab(toy, at(next));
      return ClayIconButton(
        tooltip: name,
        icon: icon,
        color: AppColors.cardSky,
        reduceMotion: reduceMotionOf(context, store),
        // At the last number that fits, there is no other setup to go to.
        onPressed: setup == null || setup == now ? null : () => _set(setup),
      );
    }

    return Row(
      children: [
        // Read out on its own, not as one text with the others on the slab.
        Expanded(
          child: Semantics(
            container: true,
            child: Text(what, style: AppText.heading),
          ),
        ),
        button(Icons.remove, l10n.labFewer(what), count - 1),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: LabTokens.countWidth),
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              '$count',
              semanticsLabel: '$what: $count',
              textAlign: TextAlign.center,
              style: AppText.heading,
            ),
          ),
        ),
        button(Icons.add, l10n.labMore(what), count + 1),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (pieceName, targetName) = switch (toy) {
      Toy.rings => (l10n.labRings, l10n.labPegs),
      Toy.hoops => (l10n.labBalls, l10n.labHoops),
      Toy.fishing => (l10n.labFish, l10n.labHooks),
      Toy.coins => (l10n.labCoins, l10n.labBanks),
    };
    return Scaffold(
      appBar: clayAppBar(
        context,
        title: l10n.tankLab,
        backTooltip: l10n.backToShelf,
        reduceMotion: reduceMotionOf(context, store),
        feedback: feedback,
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final now = labSetupOf(toy, store);
            final (:water, :pieces, :targets) = now;
            return ListView(
              padding: const EdgeInsets.all(Space.lg),
              children: [
                Text(toyName(l10n, toy), style: AppText.title),
                const SizedBox(height: Space.lg),
                ClayPanel(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        container: true,
                        child: Text(l10n.labWater, style: AppText.heading),
                      ),
                      const SizedBox(height: Space.xs),
                      Segments(
                        {
                          LabWater.thin: l10n.labThin,
                          LabWater.normal: l10n.labNormal,
                          LabWater.thick: l10n.labThick,
                        },
                        picked: water,
                        onPick: (water) => _set((
                          water: water,
                          pieces: pieces,
                          targets: targets,
                        )),
                      ),
                      const SizedBox(height: Space.lg),
                      _count(
                        context,
                        l10n,
                        pieceName,
                        pieces,
                        now,
                        (count) =>
                            (water: water, pieces: count, targets: targets),
                      ),
                      const SizedBox(height: Space.sm),
                      _count(
                        context,
                        l10n,
                        targetName,
                        targets,
                        now,
                        (count) =>
                            (water: water, pieces: pieces, targets: count),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.xl),
                FilledButton(
                  onPressed: () {
                    feedback.tap();
                    Navigator.of(context).pushNamed(labPlayRoute(toy));
                  },
                  child: Text(l10n.tutorialPlay),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
