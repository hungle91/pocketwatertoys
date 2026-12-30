import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../game/tank_game.dart';
import '../theme/backdrops.dart';
import '../theme/tokens.dart';
import 'clay.dart';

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
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.xl,
              vertical: Space.md,
            ),
            child: DecoratedBox(
              decoration: clayDecoration(color, highlight: false),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.lg,
                  vertical: Space.sm,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TankView extends StatefulWidget {
  const TankView(this.game, {super.key, required this.backdrop});

  final TankGame game;

  /// Stays the same while this view is open.
  final Backdrop backdrop;

  @override
  State<TankView> createState() => _TankViewState();
}

class _TankViewState extends State<TankView> {
  TankGame get game => widget.game;

  ImageStream? _picture;
  ImageInfo? _shown;
  late final _listener = ImageStreamListener(
    (picture, _) {
      _shown?.dispose();
      _shown = picture;
      game.backdrop = picture.image;
    },
    // The game goes on with plain water.
    onError: (e, _) => debugPrint('The backdrop was not loaded: $e'),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final asset = widget.backdrop.asset;
    if (asset == null || _picture != null) return;
    _picture = AssetImage(asset).resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _picture?.removeListener(_listener);
    game.backdrop = null;
    _shown?.dispose();
    super.dispose();
  }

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
