/// The stickers of the album, in the order in which they open. From 1.0 on that
/// order stays and none is removed: new ones go to the end.
enum Sticker {
  duck,
  starfish,
  shell,
  fish,
  crab,
  bucket,
  octopus,
  sailboat,
  seahorse,
  turtle,
  umbrella,
  jellyfish,
  lighthouse,
  whale,
  anchor,
  penguin,
  submarine,
  dolphin,
  popsicle,
  pufferfish,
  bottle,
  island,
  pearl,
  treasure;

  String get asset => 'assets/images/stickers/$name.png';
}
