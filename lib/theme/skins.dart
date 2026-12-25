import 'dart:ui';

import 'tokens.dart';

/// The names are storage keys, so renaming one loses saved data.
enum Skin {
  sunny(SkinColors.sunnyCase, SkinColors.sunnyButton, SkinColors.sunnyRim),
  bubblegum(
    SkinColors.bubblegumCase,
    SkinColors.bubblegumButton,
    SkinColors.bubblegumRim,
  ),
  mint(SkinColors.mintCase, SkinColors.mintButton, SkinColors.mintRim),
  grape(
    SkinColors.grapeCase,
    SkinColors.grapeButton,
    SkinColors.grapeRim,
    isPro: true,
  );

  const Skin(this.caseColor, this.button, this.buttonRim, {this.isPro = false});

  final Color caseColor, button, buttonRim;
  final bool isPro;
}
