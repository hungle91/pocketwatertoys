import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../game/tank_config.dart';
import '../game/tank_game.dart';
import '../theme/backdrops.dart';
import '../theme/tokens.dart';
import '../theme/toy_art.dart';
import 'clay.dart';

/// Asked for in the settings of the app, of Android or of iOS.
bool reduceMotionOf(BuildContext context, Store store) =>
    store.settings.reduceMotion ||
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);

String toyName(AppLocalizations l10n, Toy toy) => switch (toy) {
  Toy.rings => l10n.toyRings,
  Toy.hoops => l10n.toyHoops,
  Toy.fishing => l10n.toyFishing,
  Toy.coins => l10n.toyCoins,
};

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

/// What to know before a round, until its first press.
class StartCard extends StatelessWidget {
  const StartCard(
    this.game, {
    super.key,
    required this.title,
    required this.line,
    this.lineLabel,
  });

  final TankGame game;
  final String title, line;

  /// Read out in place of [line].
  final String? lineLabel;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: game.tally,
    builder: (_, tally, _) => tally.presses > 0
        ? const SizedBox.shrink()
        : HintCard(
            color: AppColors.action,
            reduceMotion: game.reduceMotion,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.xs,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppText.heading.copyWith(color: AppColors.card),
                ),
                Text(
                  line,
                  textAlign: TextAlign.center,
                  semanticsLabel: lineLabel,
                  style: AppText.label.copyWith(color: AppColors.card),
                ),
              ],
            ),
          ),
  );
}

/// Hands the image of [asset] to a game, and takes it back when disposed.
class _GameImage {
  _GameImage(this.asset, this.give);

  final String asset;
  final void Function(ui.Image? image) give;

  ImageStream? _stream;
  ImageInfo? _shown;
  late final _listener = ImageStreamListener((picture, _) {
    _shown?.dispose();
    _shown = picture;
    give(picture.image);
  }, onError: (e, _) => debugPrint('$asset was not loaded: $e'));

  void load(BuildContext context) {
    if (_stream != null) return;
    _stream = AssetImage(asset).resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  void dispose() {
    _stream?.removeListener(_listener);
    give(null);
    _shown?.dispose();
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

  // Without a picture the game draws that part itself.
  late final _pictures = [
    _GameImage(floorArt, (image) => game.floorPicture = image),
    _GameImage(widget.backdrop.asset, (image) => game.backdrop = image),
    _GameImage(switch (game.config.toy) {
      Toy.rings => ringsArt,
      Toy.hoops => hoopsArt,
      Toy.fishing => fishingArt,
      Toy.coins => coinArt,
    }, (image) => game.art = image),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final picture in _pictures) {
      picture.load(context);
    }
  }

  @override
  void dispose() {
    for (final picture in _pictures) {
      picture.dispose();
    }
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
