import 'package:material_ui/material_ui.dart';

import '../game/medals.dart';
import '../game/tank_config.dart';
import '../game/tank_game.dart';
import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'challenges.dart';

/// The best medal of [toy], which follows from its record in free play.
Medal? bestMedal(Toy toy, Store store) =>
    switch (store.records.bestPresses[Mode.free.keyOf(toy)]) {
      null => null,
      final presses => medalFor(toy, presses),
    };

String medalName(AppLocalizations l10n, Medal medal) => switch (medal) {
  Medal.gold => l10n.medalGold,
  Medal.silver => l10n.medalSilver,
  Medal.bronze => l10n.medalBronze,
};

/// A medal with its place on it, from 1 for gold to 3, so that its colour is
/// not all that tells it apart.
class MedalMark extends StatelessWidget {
  const MedalMark(this.medal, {super.key, required this.width});

  final Medal medal;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      painter: _MedalPainter(medal),
      child: Container(
        width: width,
        height: width * MedalTokens.height,
        alignment: Alignment.topCenter,
        padding: EdgeInsets.only(top: width * (1 - MedalTokens.number) / 2),
        child: SizedBox(
          height: width * MedalTokens.number,
          child: FittedBox(
            child: Text(
              '${medal.index + 1}',
              textScaler: TextScaler.noScaling,
              style: AppText.heading.copyWith(height: 1),
            ),
          ),
        ),
      ),
    ),
  );
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter(this.medal);

  final Medal medal;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width, middle = width / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * MedalTokens.outline
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.ink;
    final bottom = size.height - line.strokeWidth / 2;
    for (final side in [-1, 1]) {
      final x = middle + side * width * MedalTokens.ribbonOut;
      final half = width * MedalTokens.ribbonWidth / 2;
      final ribbon = Path()
        ..moveTo(x - half, middle)
        ..lineTo(x - half, bottom)
        ..lineTo(x, bottom - half)
        ..lineTo(x + half, bottom)
        ..lineTo(x + half, middle)
        ..close();
      canvas
        ..drawPath(ribbon, Paint()..color = AppColors.medalRibbon)
        ..drawPath(ribbon, line);
    }
    final centre = Offset(middle, middle);
    final radius = middle - line.strokeWidth / 2;
    canvas
      ..drawCircle(
        centre,
        radius,
        Paint()..color = AppColors.medals[medal.index],
      )
      ..drawCircle(centre, radius, line)
      ..drawCircle(
        centre,
        radius * MedalTokens.rim,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = line.strokeWidth / 2
          ..color = AppColors.card,
      );
  }

  @override
  bool shouldRepaint(_MedalPainter old) => old.medal != medal;
}

/// In the play bar: the best medal that the round can still earn, and its
/// presses out of those that keep it.
class MedalTally extends StatelessWidget {
  const MedalTally(this.game, this.toy, {super.key});

  final TankGame game;
  final Toy toy;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: game.tally,
    builder: (_, tally, _) {
      final presses = tally.presses;
      final medal = medalFor(toy, presses);
      if (medal == null) return const SizedBox.shrink();
      return Row(
        children: [
          const SizedBox(width: Space.md),
          Semantics(
            container: true,
            liveRegion: true,
            label: medalName(AppLocalizations.of(context), medal),
            child: MedalMark(medal, width: MedalTokens.bar),
          ),
          const SizedBox(width: Space.sm),
          PressCount(presses, most: medalPresses(toy, medal)),
        ],
      );
    },
  );
}
