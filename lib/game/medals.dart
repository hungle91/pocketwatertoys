import 'tank_config.dart';

/// What a finished round of free play earns with few presses. The best one
/// comes first: its place gives its limit, its colour and the number on it.
enum Medal { gold, silver, bronze }

/// The most presses that still earn [medal] on [toy]. First numbers, from
/// simulated players (`docs/system-design.md` section 4.10).
///
/// Nothing is stored about medals: the best one of a toy follows from its
/// fewest presses, which only go down. So from 1.0 on no number here goes down,
/// or that would take a medal back.
int medalPresses(Toy toy, Medal medal) => switch (toy) {
  Toy.rings => const [100, 130, 200],
  Toy.hoops => const [45, 60, 95],
  Toy.fishing => const [55, 75, 115],
  Toy.coins => const [50, 70, 100],
}[medal.index];

/// The medal of a finished round. During a round, the one it can still earn.
Medal? medalFor(Toy toy, int presses) => Medal.values
    .where((medal) => presses <= medalPresses(toy, medal))
    .firstOrNull;
