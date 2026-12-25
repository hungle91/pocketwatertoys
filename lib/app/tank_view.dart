import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import '../tank_game.dart';

class TankView extends StatelessWidget {
  const TankView(this.game, {super.key});

  final TankGame game;

  @override
  Widget build(BuildContext context) =>
      // Raw pointers, not taps: both pumps can be held at once and a sliding
      // thumb does not cancel the hold.
      Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => game.pointerDown(e.pointer, e.localPosition),
        onPointerUp: (e) => game.pointerUp(e.pointer),
        onPointerCancel: (e) => game.pointerUp(e.pointer),
        child: GameWidget(game: game),
      );
}
