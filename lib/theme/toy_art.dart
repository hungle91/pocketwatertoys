import 'dart:ui';

/// The picture of the bank and of a coin, made by tool/make_images.dart. The
/// bank fills the size that the physics has. The coin is grey: the game gives
/// it the colour of its piece.
const coinArt = 'assets/images/coins.png';
const coinArtWidth = 216, coinArtHeight = 532;
const bankInArt = Rect.fromLTWH(0, 0, 216, 408);
const coinInArt = Rect.fromLTWH(0, 412, 216, 120);
