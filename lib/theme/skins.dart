import 'dart:ui';

import 'tokens.dart';

class Skin {
  const Skin({
    required this.caseColor,
    required this.button,
    required this.buttonRim,
  });

  final Color caseColor, button, buttonRim;
}

abstract final class Skins {
  static const sunny = Skin(
    caseColor: SkinColors.sunnyCase,
    button: SkinColors.sunnyButton,
    buttonRim: SkinColors.sunnyRim,
  );
  static const bubblegum = Skin(
    caseColor: SkinColors.bubblegumCase,
    button: SkinColors.bubblegumButton,
    buttonRim: SkinColors.bubblegumRim,
  );
  static const mint = Skin(
    caseColor: SkinColors.mintCase,
    button: SkinColors.mintButton,
    buttonRim: SkinColors.mintRim,
  );
  static const grape = Skin(
    caseColor: SkinColors.grapeCase,
    button: SkinColors.grapeButton,
    buttonRim: SkinColors.grapeRim,
  );
}
