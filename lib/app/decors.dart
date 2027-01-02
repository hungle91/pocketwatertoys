import 'package:material_ui/material_ui.dart' hide Feedback;

import '../game/tank_config.dart';
import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/decors.dart';
import '../theme/skins.dart';
import 'milestones.dart';
import 'sheet_choice.dart';
import 'skin_case.dart';

/// What opens each decor. The plain one is always open.
const decorMilestones = {
  Decor.dots: Milestone(MilestoneKind.rounds, 25),
  Decor.stars: Milestone(MilestoneKind.stars, 32),
  Decor.candy: Milestone(MilestoneKind.streak, 10),
  Decor.waves: Milestone(MilestoneKind.rounds, 250),
  Decor.crown: Milestone(MilestoneKind.streak, 30),
};

bool isDecorOpen(Decor decor, Store store) =>
    decorMilestones[decor]?.isReached(store) ?? true;

/// The decor picked for [toy], or the plain one.
Decor decorOf(Toy toy, Store store) {
  final decor = Decor.values.asNameMap()[store.settings.decors[toy.name]];
  return decor != null && isDecorOpen(decor, store) ? decor : Decor.plain;
}

void pickDecor(Store store, Toy toy, Decor decor) => store.settings = store
    .settings
    .copyWith(decors: {...store.settings.decors, toy.name: decor.name});

String decorName(AppLocalizations l10n, Decor decor) => switch (decor) {
  Decor.plain => l10n.decorPlain,
  Decor.dots => l10n.decorDots,
  Decor.stars => l10n.decorStars,
  Decor.candy => l10n.decorCandy,
  Decor.waves => l10n.decorWaves,
  Decor.crown => l10n.decorCrown,
};

/// The decors on the sheet of [toy], shown on the [skin] it wears.
class DecorChoices extends StatelessWidget {
  const DecorChoices(
    this.toy, {
    super.key,
    required this.skin,
    required this.store,
    required this.feedback,
    required this.day,
  });

  final Toy toy;
  final Skin skin;
  final Store store;
  final Feedback feedback;
  final int day;

  @override
  Widget build(BuildContext context) => MilestoneChoices(
    values: Decor.values,
    milestones: decorMilestones,
    picked: decorOf(toy, store),
    nameOf: (decor) => decorName(AppLocalizations.of(context), decor),
    pictureOf: (decor, mark) => SkinCase(skin, decor: decor, mark: mark),
    onPick: (decor) => pickDecor(store, toy, decor),
    store: store,
    feedback: feedback,
    day: day,
  );
}
