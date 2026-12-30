import 'dart:ui';

// Made by tool/make_images.dart. A piece is grey there: the game gives it its
// own colour.

/// The picture of a ball and of a hoop: its rim, its net in front of the balls,
/// also for the narrow rim, and the base of the net behind them. The rim is
/// grey too: a hoop can be for one colour.
const hoopsArt = 'assets/images/hoops.png';
const hoopsArtSize = Size(548, 622);
const netInArt = Rect.fromLTWH(0, 0, 272, 452);
const narrowNetInArt = Rect.fromLTWH(276, 0, 272, 452);
const rimInArt = Rect.fromLTWH(0, 456, 280, 102);
const ballInArt = Rect.fromLTWH(284, 456, 160, 160);
const netBaseInArt = Rect.fromLTWH(0, 562, 192, 60);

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
