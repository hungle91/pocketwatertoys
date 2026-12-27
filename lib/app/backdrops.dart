import 'package:material_ui/material_ui.dart' hide Feedback;

import '../game/tank_config.dart';
import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/backdrops.dart';
import '../theme/tokens.dart';
import 'milestones.dart';
import 'sheet_choice.dart';

/// What opens each backdrop. The water is always open.
const backdropMilestones = {
  Backdrop.reef: Milestone(MilestoneKind.rounds, 3),
  Backdrop.pond: Milestone(MilestoneKind.stars, 16),
  Backdrop.sunset: Milestone(MilestoneKind.streak, 5),
};

bool isBackdropOpen(Backdrop backdrop, Store store) =>
    backdropMilestones[backdrop]?.isReached(store) ?? true;

/// The backdrop picked for [toy], or the water.
Backdrop backdropOf(Toy toy, Store store) {
  final name = store.settings.backdrops[toy.name];
  final backdrop = Backdrop.values.asNameMap()[name];
  return backdrop != null && isBackdropOpen(backdrop, store)
      ? backdrop
      : Backdrop.water;
}

void pickBackdrop(Store store, Toy toy, Backdrop backdrop) =>
    store.settings = store.settings.copyWith(
      backdrops: {...store.settings.backdrops, toy.name: backdrop.name},
    );

String backdropName(AppLocalizations l10n, Backdrop backdrop) =>
    switch (backdrop) {
      Backdrop.water => l10n.backdropWater,
      Backdrop.reef => l10n.backdropReef,
      Backdrop.pond => l10n.backdropPond,
      Backdrop.sunset => l10n.backdropSunset,
    };

/// A small window of a tank with [backdrop]: its lower part, where a picture
/// has the most to see. The water stays below a picture that is not there yet.
BoxDecoration backdropWindow(Backdrop backdrop) => BoxDecoration(
  borderRadius: BorderRadius.circular(Radii.md),
  gradient: const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: AppColors.water,
    stops: AppColors.waterStops,
  ),
  image: switch (backdrop.asset) {
    null => null,
    final asset => DecorationImage(
      image: AssetImage(asset),
      fit: BoxFit.cover,
      alignment: Alignment.bottomCenter,
    ),
  },
);

/// The backdrops on the sheet of [toy]. Locked ones say what is missing on
/// [day].
class BackdropChoices extends StatelessWidget {
  const BackdropChoices(
    this.toy, {
    super.key,
    required this.store,
    required this.feedback,
    required this.day,
  });

  final Toy toy;
  final Store store;
  final Feedback feedback;
  final int day;

  void _pick(Backdrop backdrop) {
    if (isBackdropOpen(backdrop, store)) {
      feedback.tap();
      pickBackdrop(store, toy, backdrop);
    } else {
      feedback.locked();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final picked = backdropOf(toy, store);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final backdrop in Backdrop.values)
          Expanded(
            child: SheetChoice(
              name: backdropName(l10n, backdrop),
              selected: backdrop == picked,
              locked: !isBackdropOpen(backdrop, store),
              onTap: () => _pick(backdrop),
              picture: (mark) => Container(
                width: SkinSheetTokens.width,
                height: SkinSheetTokens.height,
                padding: const EdgeInsets.all(Space.sm),
                decoration: backdropWindow(backdrop),
                alignment: Alignment.topCenter,
                child: SizedBox.square(
                  dimension: SkinSheetTokens.mark,
                  child: mark,
                ),
              ),
              note: switch (backdropMilestones[backdrop]) {
                final milestone? when !milestone.isReached(store) => ChoiceNote(
                  milestone.leftText(l10n, store, day),
                ),
                _ => null,
              },
            ),
          ),
      ],
    );
  }
}
