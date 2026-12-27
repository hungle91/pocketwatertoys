/// The picture behind the water of a tank. The names are storage keys, so
/// renaming one loses saved data.
enum Backdrop {
  water(null),
  reef('assets/images/tank_reef.jpg'),
  pond('assets/images/tank_pond.jpg'),
  sunset('assets/images/tank_sunset.jpg');

  const Backdrop(this.asset);

  /// Null for the plain water that the game draws itself. A picture has the
  /// shape of the tank.
  final String? asset;
}
