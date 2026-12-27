import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../game/tank_game.dart';
import '../theme/tokens.dart';

/// Asked for in the settings of the app, of Android or of iOS.
bool reduceMotionOf(BuildContext context, Store store) =>
    store.settings.reduceMotion ||
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);

/// Says something at the top of the tank, and is read out when it comes up.
/// Touches go through it.
class HintCard extends StatelessWidget {
  const HintCard({
    super.key,
    required this.color,
    required this.reduceMotion,
    required this.child,
  });

  final Color color;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (duration, curve) = reduceMotion ? Motion.fast : Motion.pop;
    return IgnorePointer(
      child: TweenAnimationBuilder(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: duration,
        curve: curve,
        builder: (_, value, card) => reduceMotion
            ? Opacity(opacity: value, child: card)
            : Transform.scale(scale: value, child: card),
        child: Semantics(
          liveRegion: true,
          child: Container(
            margin: const EdgeInsets.symmetric(
              horizontal: Space.xl,
              vertical: Space.md,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.sm,
            ),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(Radii.md),
              boxShadow: Shadows.sm,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class TankView extends StatelessWidget {
  const TankView(this.game, {super.key});

  final TankGame game;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Raw pointers, not taps: both pumps can be held at once and a sliding
    // thumb does not cancel the hold.
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => game.pointerDown(e.pointer, e.localPosition),
      onPointerUp: (e) => game.pointerUp(e.pointer),
      onPointerCancel: (e) => game.pointerUp(e.pointer),
      child: LayoutBuilder(
        builder: (_, constraints) => Stack(
          children: [
            GameWidget(game: game),
            // The pumps are drawn by the game, so they are named here.
            Positioned.fill(
              top: TankGame.tankIn(constraints.biggest).bottom,
              child: Row(
                // In every language, as the pumps are.
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (pump, name) in [
                    l10n.pumpLeft,
                    l10n.pumpRight,
                  ].indexed)
                    Expanded(
                      child: Semantics(
                        container: true,
                        button: true,
                        label: name,
                        onTap: () => game.pressUntilEmpty(pump),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
