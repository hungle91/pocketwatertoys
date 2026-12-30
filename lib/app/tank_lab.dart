import 'package:material_ui/material_ui.dart' hide Feedback;

import '../game/lab.dart';
import '../game/tank_config.dart';
import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'skins.dart';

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
    required this.onPressed,
  });

  final String toyName;
  final bool pro;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: l10n.tankLabOf(toyName),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(
        minWidth: touchMin,
        minHeight: touchMin,
      ),
      onPressed: onPressed,
      icon: Container(
        padding: const EdgeInsets.all(LabTokens.buttonPadding),
        decoration: BoxDecoration(
          color: pro ? AppColors.card : AppColors.pro,
          borderRadius: BorderRadius.circular(Radii.full),
          boxShadow: Shadows.sm,
        ),
        child: Row(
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
    AppLocalizations l10n,
    String what,
    int count,
    LabSetup now,
    LabSetup Function(int count) at,
  ) {
    Widget button(IconData icon, String name, int next) {
      final setup = fitLab(toy, at(next));
      return IconButton(
        tooltip: name,
        icon: Icon(icon),
        color: AppColors.ink,
        disabledColor: AppColors.inkDisabled,
        // At the last number that fits, there is no other setup to go to.
        onPressed: setup == null || setup == now ? null : () => _set(setup),
      );
    }

    return Row(
      children: [
        Expanded(child: Text(what, style: AppText.heading)),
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
    final (name, pieceName, targetName) = switch (toy) {
      Toy.rings => (l10n.toyRings, l10n.labRings, l10n.labPegs),
      Toy.hoops => (l10n.toyHoops, l10n.labBalls, l10n.labHoops),
    };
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
        title: Text(l10n.tankLab, style: AppText.title),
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
                Text(name, style: AppText.title),
                const SizedBox(height: Space.lg),
                Text(l10n.labWater, style: AppText.heading),
                const SizedBox(height: Space.xs),
                SegmentedButton(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  style: segmentStyle(context),
                  segments: [
                    for (final (water, name) in [
                      (LabWater.thin, l10n.labThin),
                      (LabWater.normal, l10n.labNormal),
                      (LabWater.thick, l10n.labThick),
                    ])
                      ButtonSegment(value: water, label: Text(name)),
                  ],
                  selected: {water},
                  onSelectionChanged: (selected) => _set((
                    water: selected.single,
                    pieces: pieces,
                    targets: targets,
                  )),
                ),
                const SizedBox(height: Space.lg),
                _count(
                  l10n,
                  pieceName,
                  pieces,
                  now,
                  (count) => (water: water, pieces: count, targets: targets),
                ),
                const SizedBox(height: Space.sm),
                _count(
                  l10n,
                  targetName,
                  targets,
                  now,
                  (count) => (water: water, pieces: pieces, targets: count),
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
