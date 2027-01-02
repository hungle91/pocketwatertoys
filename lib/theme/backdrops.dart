/// The picture behind the water of a tank. The names are storage keys, so
/// renaming one loses saved data.
enum Backdrop {
  water('assets/images/tank_sea.jpg'),
  reef('assets/images/tank_reef.jpg'),
  pond('assets/images/tank_pond.jpg'),
  sunset('assets/images/tank_sunset.jpg'),
  jellyfish('assets/images/tank_jellyfish.jpg'),
  castle('assets/images/tank_castle.jpg');

  const Backdrop(this.asset);

  /// Has the shape of the tank. Until it is there, the game draws plain water.
  final String asset;
}
