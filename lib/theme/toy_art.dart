import 'dart:ui';

// Made by tool/make_images.dart. A piece is grey there: the game gives it its
// own colour.

/// The picture of a fish, its mouth at the right, and of a hook. The fish
/// fills the size that the physics has.
const fishingArt = 'assets/images/fishing.png';
const fishingArtSize = Size(276, 290);
const fishInArt = Rect.fromLTWH(0, 0, 276, 96);
const hookInArt = Rect.fromLTWH(0, 100, 120, 190);

/// The picture of a bank and of a coin. The bank fills the size that the
/// physics has.
const coinArt = 'assets/images/coins.png';
const coinArtSize = Size(216, 532);
const bankInArt = Rect.fromLTWH(0, 0, 216, 408);
const coinInArt = Rect.fromLTWH(0, 412, 216, 120);
