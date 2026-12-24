import 'package:flame/game.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;

import 'app/settings.dart';
import 'l10n/app_localizations.dart';
import 'services/feedback.dart';
import 'services/phone_output.dart';
import 'services/store.dart';
import 'sim.dart';
import 'tank_game.dart';
import 'theme/skins.dart';
import 'theme/tokens.dart';

/// Phase 0 measurements. H6: share of gameplay frames whose build + raster
/// time fits in 16.7 ms. H1: rounds a tester finishes in one sitting.
class Session {
  static int rounds = 0;
  static int frames = 0, onTime = 0, worstUs = 0, buildUs = 0, rasterUs = 0;
  static bool recording = false;

  static void init() {
    SchedulerBinding.instance.addTimingsCallback((timings) {
      if (!recording) return;
      for (final t in timings) {
        final us = (t.buildDuration + t.rasterDuration).inMicroseconds;
        frames++;
        if (us <= 16700) onTime++;
        if (us > worstUs) worstUs = us;
        buildUs += t.buildDuration.inMicroseconds;
        rasterUs += t.rasterDuration.inMicroseconds;
      }
    });
  }

  /// Test readout for the owner, not product text, so it stays out of the
  /// `.arb` files.
  static String get summary => 'Rounds finished: $rounds\n$frameSummary';

  static String get frameSummary => frames == 0
      ? 'no frames yet'
      : '${(100 * onTime / frames).toStringAsFixed(1)}% of $frames frames '
            '≤16.7 ms · worst ${(worstUs / 1000).round()} ms\n'
            'avg build ${(buildUs / frames / 1000).toStringAsFixed(1)} ms · '
            'raster ${(rasterUs / frames / 1000).toStringAsFixed(1)} ms';
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeForge2D();
  Session.init();
  final store = await Store.load();
  runApp(
    PocketWaterToysApp(store: store, feedback: Feedback(store, PhoneOutput())),
  );
}

class PocketWaterToysApp extends StatelessWidget {
  const PocketWaterToysApp({
    super.key,
    required this.store,
    required this.feedback,
  });

  final Store store;
  final Feedback feedback;

  @override
  Widget build(BuildContext context) {
    final rounds = store.rounds;
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      // The delegate list generated in AppLocalizations is for
      // package:flutter/material.dart, not material_ui.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.action,
          primary: AppColors.action,
          onPrimary: AppColors.onAction,
        ),
        scaffoldBackgroundColor: AppColors.wall,
      ),
      // Closed in the middle of a round, the app opens on that round with the
      // shelf below it.
      initialRoute: rounds.byToy.containsKey(rounds.playing)
          ? '/${rounds.playing}'
          : null,
      routes: {
        '/': (_) => ShelfScreen(feedback: feedback),
        '/settings': (_) => SettingsScreen(store: store, feedback: feedback),
        for (final toy in Toy.values)
          '/${toy.name}': (_) =>
              PlayScreen(toy, store: store, feedback: feedback),
      },
    );
  }
}

class ShelfScreen extends StatefulWidget {
  const ShelfScreen({super.key, required this.feedback});

  final Feedback feedback;

  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen> {
  void _open(String route) {
    widget.feedback.tap();
    Navigator.of(context).pushNamed(route);
  }

  Widget _shelf(List<Widget> toys) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: toys,
      ),
      Container(
        height: ShelfTokens.boardHeight,
        margin: const EdgeInsets.symmetric(horizontal: Space.md),
        decoration: BoxDecoration(
          color: AppColors.shelfBoard,
          borderRadius: BorderRadius.circular(Radii.sm),
          boxShadow: Shadows.md,
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the play screen above closes, to refresh the session
    // numbers.
    ModalRoute.isCurrentOf(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                children: [
                  const SizedBox(height: Space.md),
                  // Clear of the settings button.
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.sm + touchMin - Space.lg,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.appTitle, style: AppText.display),
                    ),
                  ),
                  Text(
                    l10n.shelfSubtitle,
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: AppColors.inkMuted),
                  ),
                  const Spacer(),
                  _shelf([
                    ToyCase(
                      label: l10n.toyRings,
                      skin: defaultSkins[Toy.rings]!,
                      icon: Icons.trip_origin,
                      onTap: () => _open('/${Toy.rings.name}'),
                    ),
                    ToyCase(
                      label: l10n.toyHoops,
                      skin: defaultSkins[Toy.hoops]!,
                      icon: Icons.sports_basketball,
                      onTap: () => _open('/${Toy.hoops.name}'),
                    ),
                  ]),
                  const Spacer(),
                  _shelf([
                    ToyCase(
                      label: l10n.toySoon(l10n.toyFishing),
                      skin: Skins.mint,
                      icon: Icons.phishing,
                    ),
                    ToyCase(
                      label: l10n.toySoon(l10n.toyCoins),
                      skin: Skins.grape,
                      icon: Icons.savings,
                    ),
                  ]),
                  const Spacer(),
                  Text(
                    Session.summary,
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(color: AppColors.inkMuted),
                  ),
                ],
              ),
            ),
            Positioned(
              top: Space.sm,
              right: Space.sm,
              child: IconButton(
                tooltip: l10n.settingsTitle,
                icon: const Icon(Icons.settings, color: AppColors.ink),
                onPressed: () => _open('/settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A miniature toy standing on the shelf. Without [onTap] it is a preview.
class ToyCase extends StatelessWidget {
  const ToyCase({
    super.key,
    required this.label,
    required this.skin,
    required this.icon,
    this.onTap,
  });

  final String label;
  final Skin skin;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    Widget dot() => Container(
      width: ToyCaseTokens.button,
      height: ToyCaseTokens.button,
      decoration: BoxDecoration(color: skin.button, shape: BoxShape.circle),
    );
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              width: ToyCaseTokens.width,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppText.label,
              ),
            ),
            const SizedBox(height: Space.sm),
            Container(
              width: ToyCaseTokens.width,
              height: ToyCaseTokens.height,
              padding: const EdgeInsets.all(Space.md),
              decoration: BoxDecoration(
                color: skin.caseColor,
                borderRadius: BorderRadius.circular(Radii.lg),
                boxShadow: Shadows.sm,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.md),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: AppColors.water,
                          stops: AppColors.waterStops,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          icon,
                          size: ToyCaseTokens.icon,
                          color: AppColors.gloss,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [dot(), dot()],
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

class PlayScreen extends StatefulWidget {
  const PlayScreen(
    this.toy, {
    super.key,
    required this.store,
    required this.feedback,
  });

  final Toy toy;
  final Store store;
  final Feedback feedback;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  late final Feedback _feedback = widget.feedback;
  late final TankGame game = TankGame(
    widget.toy,
    saved: widget.store.rounds.byToy[widget.toy.name],
    onPress: _feedback.press,
    onEmpty: _feedback.pumpEmpty,
    onHit: _feedback.hit,
    onLand: (allDone) => allDone ? _feedback.done() : _feedback.score(),
    onStep: (dt) => _feedback.pump(
      dt,
      jets: [for (final pump in game.sim.pumps) pump.jet],
      push: game.sim.push,
    ),
  );
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    Session.recording = true;
    game.done.addListener(() {
      if (!game.done.value) return;
      Session.rounds++;
      _keep(null);
    });
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        // Not once this screen is closing: the player is back on the shelf.
        final open = ModalRoute.of(context)?.isActive ?? false;
        if (state != AppLifecycleState.resumed && open) _leave(playing: true);
      },
    );
  }

  /// Stores [round] as this toy's unfinished round; null forgets it.
  void _keep(Map<String, dynamic>? round, {bool playing = false}) {
    final toy = widget.toy.name;
    widget.store.rounds = widget.store.rounds.put(
      toy,
      round,
      playing: playing ? toy : null,
    );
  }

  /// The app leaves the foreground ([playing]) or this screen closes. Not done
  /// in [dispose]: the game's sim is gone by then.
  void _leave({required bool playing}) {
    game.letGo();
    _feedback.stopPump();
    // The round is over once the last piece has scored, even if it still falls.
    if (game.sim.done) game.done.value = true;
    if (!game.done.value) _keep(game.sim.save(), playing: playing);
  }

  void _restart() {
    _feedback.tap();
    game.restart();
    _keep(null);
  }

  void _toShelf() {
    _feedback.tap();
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    Session.recording = false;
    debugPrint('H6 ${Session.frameSummary} · rounds ${Session.rounds}');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    game.reduceMotion =
        widget.store.settings.reduceMotion ||
        MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: defaultSkins[widget.toy]!.caseColor,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                SizedBox(
                  height: PlayBarTokens.height,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: l10n.backToShelf,
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.ink,
                        ),
                        onPressed: _toShelf,
                      ),
                      const Spacer(),
                      ValueListenableBuilder(
                        valueListenable: game.scored,
                        builder: (_, scored, _) => Text(
                          '$scored / ${game.sim.pieces.length}',
                          style: AppText.heading,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: l10n.startOver,
                        icon: const Icon(Icons.refresh, color: AppColors.ink),
                        onPressed: _restart,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  // Raw pointers, not taps: both pumps can be held at once and
                  // a sliding thumb does not cancel the hold.
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) =>
                        game.pointerDown(e.pointer, e.localPosition),
                    onPointerUp: (e) => game.pointerUp(e.pointer),
                    onPointerCancel: (e) => game.pointerUp(e.pointer),
                    child: PopScope(
                      onPopInvokedWithResult: (didPop, _) {
                        if (didPop) _leave(playing: false);
                      },
                      child: GameWidget(game: game),
                    ),
                  ),
                ),
              ],
            ),
            ValueListenableBuilder(
              valueListenable: game.done,
              builder: (_, done, _) => done
                  ? Align(
                      alignment: const Alignment(0, -0.2),
                      child: Card(
                        color: AppColors.card,
                        child: Padding(
                          padding: const EdgeInsets.all(Space.xl),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.resultTitle,
                                textAlign: TextAlign.center,
                                style: AppText.title,
                              ),
                              const SizedBox(height: Space.xs),
                              Text(
                                l10n.resultStats(
                                  game.sim.time,
                                  game.sim.presses,
                                ),
                                textAlign: TextAlign.center,
                                style: AppText.body,
                              ),
                              const SizedBox(height: Space.md),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: Space.md,
                                children: [
                                  FilledButton(
                                    onPressed: _restart,
                                    child: Text(l10n.playAgain),
                                  ),
                                  OutlinedButton(
                                    onPressed: _toShelf,
                                    child: Text(l10n.toShelf),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
