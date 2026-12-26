import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../game/tank_game.dart';

/// Asked for in the settings of the app, of Android or of iOS.
bool reduceMotionOf(BuildContext context, Store store) =>
    store.settings.reduceMotion ||
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);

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
