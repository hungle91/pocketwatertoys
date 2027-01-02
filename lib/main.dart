import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart' hide Feedback;

import 'app/album.dart';
import 'app/archive.dart';
import 'app/backdrops.dart';
import 'app/challenges.dart';
import 'app/clay.dart';
import 'app/daily.dart';
import 'app/decors.dart';
import 'app/medals.dart';
import 'app/pro.dart';
import 'app/result.dart';
import 'app/settings.dart';
import 'app/share.dart';
import 'app/skin_case.dart';
import 'app/skins.dart';
import 'app/tank_lab.dart';
import 'app/tank_view.dart';
import 'app/tutorial.dart';
import 'game/challenges.dart';
import 'game/daily.dart';
import 'game/lab.dart';
import 'game/medals.dart';
import 'game/tank_config.dart';
import 'game/tank_game.dart';
import 'l10n/app_localizations.dart';
import 'services/ads.dart';
import 'services/analytics.dart';
import 'services/feedback.dart';
import 'services/phone_ads.dart';
import 'services/phone_analytics.dart';
import 'services/phone_billing.dart';
import 'services/phone_output.dart';
import 'services/phone_share.dart';
import 'services/purchases.dart';
import 'services/store.dart';
import 'theme/backdrops.dart';
import 'theme/decors.dart';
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
  // Before UMP, which hands its answer to Firebase.
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase did not start: $e');
  }
  // Debug and profile builds share the Firebase project of the release.
  final analytics = Analytics(
    store,
    PhoneAnalytics(),
    collect: kReleaseMode || const bool.fromEnvironment('ANALYTICS'),
  );
  runApp(
    PocketWaterToysApp(
      store: store,
      feedback: Feedback(store, PhoneOutput()),
      // Made before the first frame: the App Store hands over a purchase that
      // was left unfinished only once, right after launch.
      purchases: Purchases(store, PhoneBilling(), analytics),
      ads: Ads(store, PhoneAds(), analytics),
      analytics: analytics,
      share: sharePng,
    ),
  );
}

/// The session from which the shelf offers Pro.
const proCardSessions = 3;

/// Counts the sessions in `progress.sessions`: one for every launch, and one
/// for every return after [SessionTokens.away] out of the foreground.
class Sessions {
  Sessions(this._store, {this.onStart});

  final Store _store;
  final VoidCallback? onStart;

  /// Kept in memory only, so every launch is a new session.
  DateTime? _leftAt;

  void start() {
    _store.progress = _store.progress.copyWith(
      sessions: _store.progress.sessions + 1,
    );
    onStart?.call();
  }

  void left(DateTime now) => _leftAt ??= now;

  /// Whether coming back at [now] has started a session.
  bool back(DateTime now) {
    final leftAt = _leftAt;
    _leftAt = null;
    if (leftAt == null || now.difference(leftAt) < SessionTokens.away) {
      return false;
    }
    start();
    return true;
  }
}

/// [color] for a switch that is off; one that is on keeps that of the theme.
WidgetStateProperty<Color?> _whenOff(Color color) =>
    WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? null : color,
    );

/// Whether a screen this wide has room for the banner.
bool fitsBanner(double width) => width >= AdTokens.bannerWidth;

/// Tells [Ads] whether the shelf is in view: no page lies over it. A sheet is
/// not a page.
class ShelfWatch extends NavigatorObserver {
  ShelfWatch(this._ads);

  final Ads _ads;
  final _pages = <Route<dynamic>>{};

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && previousRoute != null) _pages.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _pages.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _pages.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _pages.remove(oldRoute);
    if (newRoute is PageRoute) _pages.add(newRoute);
  }

  /// Called once after the calls above, also for the routes of a launch.
  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    final view = View.of(navigator!.context);
    _ads.shelfInView(
      _pages.isEmpty,
      slot: fitsBanner(view.physicalSize.width / view.devicePixelRatio),
    );
  }
}

class PocketWaterToysApp extends StatefulWidget {
  const PocketWaterToysApp({
    super.key,
    required this.store,
    required this.feedback,
    required this.purchases,
    required this.ads,
    required this.analytics,
    required this.share,
    this.clock = DateTime.now,
  });

  final Store store;
  final Feedback feedback;
  final Purchases purchases;
  final Ads ads;
  final Analytics analytics;
  final ShareImage share;

  /// Tells the day of the daily tank.
  final DateTime Function() clock;

  @override
  State<PocketWaterToysApp> createState() => _PocketWaterToysAppState();
}

class _PocketWaterToysAppState extends State<PocketWaterToysApp> {
  late final _sessions = Sessions(
    widget.store,
    onStart: widget.ads.sessionStarted,
  );
  late final _shelfWatch = ShelfWatch(widget.ads);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _sessions.start();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) {
          _sessions.left(DateTime.now());
        } else if (_sessions.back(DateTime.now())) {
          widget.purchases.reconcile();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// The route of the round that the app was closed in, if it can go on: a
  /// daily tank is gone with its day, and a challenge may have left the list.
  String? get _openRound {
    final store = widget.store;
    final Rounds(:playing, :unfinished) = store.rounds;
    final round = unfinished[playing];
    if (playing == null || round == null) return null;
    if (playing.startsWith('${Mode.challenge.name}.')) {
      final challenge = challenges.where((c) => c.key == playing).firstOrNull;
      return challenge == null ? null : challengeRoute(challenge);
    }
    final day = round['day'];
    for (final toy in Toy.values) {
      // Pro may be gone since then.
      if (playing == Mode.lab.keyOf(toy)) {
        return store.pro ? labPlayRoute(toy) : null;
      }
      if (playing == Mode.archive.keyOf(toy)) {
        return store.pro && day is int ? pastRoute(toy, day) : null;
      }
    }
    return day == null || day == dayKey(widget.clock()) ? '/$playing' : null;
  }

  @override
  Widget build(BuildContext context) {
    final PocketWaterToysApp(
      :store,
      :feedback,
      :purchases,
      :ads,
      :analytics,
      :share,
      :clock,
    ) = widget;
    PlayScreen play(Toy toy, Mode mode, {Challenge? challenge, int? pastDay}) =>
        PlayScreen(
          toy,
          mode,
          challenge: challenge,
          pastDay: pastDay,
          store: store,
          feedback: feedback,
          ads: ads,
          analytics: analytics,
          share: share,
          clock: clock,
        );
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
      navigatorObservers: [_shelfWatch],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.action,
          primary: AppColors.action,
          onPrimary: AppColors.onAction,
        ),
        scaffoldBackgroundColor: AppColors.wall,
        filledButtonTheme: FilledButtonThemeData(
          style: clayButton(
            AppColors.action,
            AppColors.onAction,
            reduceMotion: (context) => reduceMotionOf(context, store),
          ),
        ),
        switchTheme: SwitchThemeData(
          trackColor: _whenOff(AppColors.cardSky),
          trackOutlineColor: _whenOff(AppColors.inkMuted),
          thumbColor: _whenOff(AppColors.inkMuted),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: clayButton(
            AppColors.cardSky,
            AppColors.action,
            reduceMotion: (context) => reduceMotionOf(context, store),
          ),
        ),
      ),
      // Closed in the middle of a round, the app opens on that round; before
      // the tutorial has been seen, on the tutorial. The shelf is below it, and
      // the page with the challenges is below one of them.
      initialRoute:
          _openRound ?? (store.progress.tutorialSeen ? null : '/tutorial'),
      routes: {
        '/': (_) => ShelfScreen(
          store: store,
          feedback: feedback,
          ads: ads,
          clock: clock,
        ),
        '/settings': (_) => SettingsScreen(
          store: store,
          feedback: feedback,
          purchases: purchases,
          ads: ads,
          readout: Session.summary,
        ),
        '/pro': (context) => ProScreen(
          store: store,
          feedback: feedback,
          purchases: purchases,
          source: ModalRoute.of(context)!.settings.arguments! as ProSource,
        ),
        '/tutorial': (_) => TutorialScreen(store: store, feedback: feedback),
        for (final toy in Toy.values) ...{
          '/${Mode.free.keyOf(toy)}': (_) => play(toy, Mode.free),
          '/${Mode.daily.keyOf(toy)}': (_) => play(toy, Mode.daily),
          labRoute(toy): (_) =>
              LabScreen(toy, store: store, feedback: feedback),
          labPlayRoute(toy): (_) => play(toy, Mode.lab),
        },
        '/challenges': (_) =>
            ChallengesScreen(store: store, feedback: feedback),
        albumRoute: (_) => AlbumScreen(store: store, feedback: feedback),
        for (final challenge in challenges)
          challengeRoute(challenge): (_) =>
              play(challenge.tank.toy, Mode.challenge, challenge: challenge),
        archiveRoute: (_) =>
            ArchiveScreen(store: store, feedback: feedback, clock: clock),
      },
      // The rounds on past tanks: there are too many days to list them above.
      onGenerateRoute: (settings) => switch (parsePastRoute(settings.name)) {
        (final toy, final day) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => play(toy, Mode.archive, pastDay: day),
        ),
        null => null,
      },
    );
  }
}

class ShelfScreen extends StatefulWidget {
  const ShelfScreen({
    super.key,
    required this.store,
    required this.feedback,
    required this.ads,
    required this.clock,
  });

  final Store store;
  final Feedback feedback;
  final Ads ads;
  final DateTime Function() clock;

  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen> {
  late final AppLifecycleListener _lifecycle;
  final _scroll = ScrollController();
  final _cases = {for (final toy in Toy.values) toy: GlobalKey()};

  /// While the sheet of a toy on a lower tier is open, the shelf has this much
  /// more to scroll, so that the toy can go up above the sheet.
  double _room = 0;

  @override
  void initState() {
    super.initState();
    // A borrowed skin may have run out in the meantime, or the day be over.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _open(String route, {Object? arguments}) {
    widget.feedback.tap();
    Navigator.of(context).pushNamed(route, arguments: arguments);
  }

  /// Opens the sheet with the looks of [toy]. The toy changes behind the
  /// sheet, so the shelf first scrolls it to the top, clear of the sheet, and
  /// back to where it was once the sheet is closed. One on a [lower] tier
  /// needs room for that.
  Future<void> _openSkins(Toy toy, String name, {required bool lower}) async {
    widget.feedback.tap();
    final (duration, curve) = Motion.base;
    final from = _scroll.offset;
    if (lower) setState(() => _room = _scroll.position.viewportDimension);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Scrollable.ensureVisible(
        _cases[toy]!.currentContext!,
        // One on the first tier only comes back down into view.
        alignmentPolicy: lower
            ? ScrollPositionAlignmentPolicy.explicit
            : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        duration: duration,
        curve: curve,
      );
    });
    await showSkinSheet(
      context,
      toy,
      name,
      store: widget.store,
      feedback: widget.feedback,
      ads: widget.ads,
      clock: widget.clock,
    );
    if (!mounted) return;
    // Less far, if the shelf got shorter under the sheet.
    final back = math.min(
      from,
      math.max(0.0, _scroll.position.maxScrollExtent - _room),
    );
    if (_scroll.offset != back) {
      await _scroll.animateTo(back, duration: duration, curve: curve);
    }
    if (mounted) setState(() => _room = 0);
  }

  void _openLab(Toy toy) => widget.store.pro
      ? _open(labRoute(toy))
      : _open('/pro', arguments: ProSource.lab);

  Widget _dailyButton(AppLocalizations l10n, Toy toy, String name) {
    final done = widget.store.daily.has(toy.name, dayKey(widget.clock()));
    return OutlinedButton(
      clipBehavior: Clip.none,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
        // Named, so that a test does not measure the wide test font.
        textStyle: TextTheme.of(context).labelLarge!.merge(AppText.label),
      ),
      onPressed: () => _open('/${Mode.daily.keyOf(toy)}'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.xs,
        children: [
          Icon(
            done ? Icons.check_circle : Icons.today,
            size: DailyTokens.icon,
            color: done ? AppColors.success : null,
          ),
          Flexible(
            child: Text(
              l10n.today,
              textAlign: TextAlign.center,
              semanticsLabel: done
                  ? l10n.dailyTankDone(name)
                  : l10n.dailyTankOf(name),
            ),
          ),
        ],
      ),
    );
  }

  /// One board of the shelf with [toys] on it, and their names and buttons
  /// below it.
  List<Widget> _tier(
    AppLocalizations l10n,
    List<(Toy, String, IconData)> toys, {
    required bool lower,
  }) {
    final now = DateTime.now();
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final (toy, name, icon) in toys)
            Flexible(
              child: SizedBox(
                key: _cases[toy],
                width: ToyCaseTokens.cell,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    ToyCase(
                      label: name,
                      skin: skinOf(toy, widget.store, now),
                      backdrop: backdropOf(toy, widget.store),
                      decor: decorOf(toy, widget.store),
                      icon: icon,
                      medal: bestMedal(toy, widget.store),
                      onTap: () => _open('/${Mode.free.keyOf(toy)}'),
                    ),
                    PositionedDirectional(
                      top: 0,
                      end: 0,
                      child: LabButton(
                        toyName: name,
                        pro: widget.store.pro,
                        reduceMotion: reduceMotionOf(context, widget.store),
                        onPressed: () => _openLab(toy),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      Container(
        height: ShelfTokens.boardHeight,
        margin: const EdgeInsets.symmetric(horizontal: Space.md),
        decoration: BoxDecoration(
          color: AppColors.shelfBoard,
          borderRadius: BorderRadius.circular(Radii.sm),
          boxShadow: Shadows.md,
          image: const DecorationImage(
            image: AssetImage('assets/images/shelf_board.jpg'),
            fit: BoxFit.fitHeight,
            repeat: ImageRepeat.repeatX,
          ),
        ),
      ),
      const SizedBox(height: Space.md),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (toy, name, _) in toys)
            Flexible(
              child: SizedBox(
                width: ToyCaseTokens.cell,
                child: Column(
                  children: [
                    // Read out with the case.
                    ExcludeSemantics(
                      child: Text(
                        name,
                        textAlign: TextAlign.center,
                        style: AppText.label,
                      ),
                    ),
                    const SizedBox(height: Space.xs),
                    // Large text leaves no room for both in one row.
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        _dailyButton(l10n, toy, name),
                        ClayIconButton(
                          tooltip: l10n.changeLook(name),
                          icon: Icons.palette,
                          reduceMotion: reduceMotionOf(context, widget.store),
                          onPressed: () => _openSkins(toy, name, lower: lower),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ];
  }

  Widget _shelf(AppLocalizations l10n, double width) {
    final toys = [
      for (final (toy, icon) in const [
        (Toy.rings, Icons.trip_origin),
        (Toy.hoops, Icons.sports_basketball),
        (Toy.fishing, Icons.phishing),
        (Toy.coins, Icons.savings),
      ])
        (toy, toyName(l10n, toy), icon),
    ];
    // Two toys to a tier on a phone, however narrow.
    final perTier = math.max(2, width ~/ ToyCaseTokens.cell);
    return Column(
      children: [
        for (var first = 0; first < toys.length; first += perTier) ...[
          if (first > 0) const SizedBox(height: Space.xxl),
          ..._tier(
            l10n,
            toys.skip(first).take(perTier).toList(),
            lower: first > 0,
          ),
        ],
        _card(
          color: AppColors.cardPeach,
          leading: const Icon(Icons.star, color: AppColors.ink),
          label: l10n.challenges,
          count: StarCount(of: challenges, stars: widget.store.progress.stars),
          onTap: () => _open('/challenges'),
        ),
        _card(
          color: AppColors.cardSky,
          leading: const Icon(Icons.auto_stories, color: AppColors.ink),
          label: l10n.album,
          count: StickerCount(widget.store),
          onTap: () => _open(albumRoute),
        ),
        if (widget.store.progress.sessions >= proCardSessions &&
            !widget.store.pro)
          _card(
            color: AppColors.cardLilac,
            leading: const ProBadge(),
            label: l10n.shelfPro,
            onTap: () => _open('/pro', arguments: ProSource.shelf),
          ),
        // The view that scrolls would cut off the shadow of the last card.
        const SizedBox(height: Space.lg),
      ],
    );
  }

  Widget _card({
    required Color color,
    required Widget leading,
    required String label,
    Widget? count,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 0),
    child: MergeSemantics(
      child: Semantics(
        button: true,
        child: ClayCard(
          color: color,
          reduceMotion: reduceMotionOf(context, widget.store),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: touchMin),
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            child: Row(
              spacing: Space.sm,
              children: [
                leading,
                Expanded(child: Text(label, style: AppText.label)),
                ?count,
                const Icon(Icons.chevron_right, color: AppColors.ink),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the play screen above closes, to refresh the skins and the
    // daily tanks.
    ModalRoute.isCurrentOf(context);
    final l10n = AppLocalizations.of(context);
    final wide = fitsBanner(MediaQuery.sizeOf(context).width);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.wall,
        image: DecorationImage(
          image: AssetImage('assets/images/wall.jpg'),
          fit: BoxFit.cover,
        ),
      ),
      child: Scaffold(
        backgroundColor: AppColors.clear,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(Space.lg),
                      child: Column(
                        children: [
                          const SizedBox(height: Space.md),
                          // Clear of the buttons in both corners.
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: Space.sm + touchMin - Space.lg,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                l10n.appTitle,
                                style: AppText.display,
                              ),
                            ),
                          ),
                          ListenableBuilder(
                            listenable: widget.store,
                            builder: (_, _) => Text(
                              switch (streakOn(
                                dayKey(widget.clock()),
                                widget.store.daily.done,
                              )) {
                                0 => l10n.shelfSubtitle,
                                final streak => l10n.streak(streak),
                              },
                              textAlign: TextAlign.center,
                              style: AppText.body.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ),
                          Expanded(
                            // Two tiers and the cards do not fit on most
                            // phones. Where they do, they stand in the middle,
                            // also while there is more room to scroll below.
                            child: LayoutBuilder(
                              builder: (_, view) => SingleChildScrollView(
                                controller: _scroll,
                                padding: EdgeInsets.only(bottom: _room),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: view.maxHeight,
                                  ),
                                  child: Center(
                                    child: Padding(
                                      // Clear of the line above.
                                      padding: const EdgeInsets.only(
                                        top: Space.md,
                                      ),
                                      child: LayoutBuilder(
                                        builder: (_, box) => ListenableBuilder(
                                          listenable: widget.store,
                                          builder: (_, _) =>
                                              _shelf(l10n, box.maxWidth),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      top: Space.sm,
                      left: Space.sm,
                      child: ClayIconButton(
                        tooltip: l10n.archive,
                        icon: Icons.calendar_month,
                        reduceMotion: reduceMotionOf(context, widget.store),
                        onPressed: () => _open(archiveRoute),
                      ),
                    ),
                    Positioned(
                      top: Space.sm,
                      right: Space.sm,
                      child: ClayIconButton(
                        tooltip: l10n.settingsTitle,
                        icon: Icons.settings,
                        reduceMotion: reduceMotionOf(context, widget.store),
                        onPressed: () => _open('/settings'),
                      ),
                    ),
                  ],
                ),
              ),
              ListenableBuilder(
                listenable: widget.store,
                builder: (_, _) => wide && !widget.store.pro
                    ? AdSlot(widget.ads)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The banner slot of the shelf (`adSlot`). It keeps its height while no
/// banner is loaded, so that nothing jumps when one arrives.
class AdSlot extends StatelessWidget {
  const AdSlot(this.ads, {super.key});

  final Ads ads;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.only(top: Space.sm),
    alignment: Alignment.center,
    child: SizedBox(
      width: AdTokens.bannerWidth,
      height: AdTokens.bannerHeight,
      child: ListenableBuilder(
        listenable: ads,
        builder: (_, _) => ads.banner ?? const SizedBox.shrink(),
      ),
    ),
  );
}

/// A miniature toy standing on the shelf.
class ToyCase extends StatefulWidget {
  const ToyCase({
    super.key,
    required this.label,
    required this.skin,
    required this.backdrop,
    required this.decor,
    required this.icon,
    this.medal,
    required this.onTap,
  });

  final String label;
  final Skin skin;
  final Backdrop backdrop;
  final Decor decor;
  final IconData icon;

  /// The best one of the toy.
  final Medal? medal;
  final VoidCallback onTap;

  @override
  State<ToyCase> createState() => _ToyCaseState();
}

class _ToyCaseState extends State<ToyCase> {
  bool _pressed = false;

  void _press(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) {
    final (duration, curve) = Motion.fast;
    return Semantics(
      button: true,
      // Not as the value, which Android reads out before the label.
      label: [
        widget.label,
        if (widget.medal case final medal?)
          medalName(AppLocalizations.of(context), medal),
      ].join('\n'),
      child: GestureDetector(
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? ToyCaseTokens.pressedScale : 1,
          alignment: Alignment.bottomCenter,
          duration: duration,
          curve: curve,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              CasePlastic(
                skin: widget.skin,
                decor: widget.decor,
                printScale: DecorTokens.shelfScale,
                size: const Size(ToyCaseTokens.width, ToyCaseTokens.height),
                padding: Space.md,
                radius: Radii.lg,
                shadow: _pressed ? null : Shadows.sm,
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: backdropWindow(widget.backdrop),
                        child: Center(
                          child: Icon(
                            widget.icon,
                            size: ToyCaseTokens.icon,
                            color: AppColors.target,
                            // An outline, as white does not stand out on water.
                            shadows: [
                              for (var i = 0; i < 8; i++)
                                Shadow(
                                  color: AppColors.pieceOutline,
                                  offset: Offset.fromDirection(
                                    i * math.pi / 4,
                                    ToyCaseTokens.iconOutline,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                    SkinButtons(
                      widget.skin,
                      decor: widget.decor,
                      size: ToyCaseTokens.button,
                    ),
                  ],
                ),
              ),
              if (widget.medal case final medal?)
                PositionedDirectional(
                  top: Space.xs,
                  start: -Space.sm,
                  child: MedalMark(medal, width: MedalTokens.shelf),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayScreen extends StatefulWidget {
  const PlayScreen(
    this.toy,
    this.mode, {
    super.key,
    this.challenge,
    this.pastDay,
    required this.store,
    required this.feedback,
    required this.ads,
    required this.analytics,
    required this.share,
    required this.clock,
  }) : assert((mode == Mode.challenge) == (challenge != null)),
       assert((mode == Mode.archive) == (pastDay != null));

  final Toy toy;
  final Mode mode;

  /// Only in [Mode.challenge].
  final Challenge? challenge;

  /// The day that is played in [Mode.archive], null in the other modes.
  final int? pastDay;
  final Store store;
  final Feedback feedback;
  final Ads ads;
  final Analytics analytics;
  final ShareImage share;
  final DateTime Function() clock;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  late final Feedback _feedback = widget.feedback;

  /// Kept while this screen is open, even when it was borrowed and runs out.
  late final Skin _skin = skinOf(widget.toy, widget.store, DateTime.now());

  late final Backdrop _backdrop = backdropOf(widget.toy, widget.store);

  Challenge? get _challenge => widget.challenge;

  /// The tank with a rule that gives the round its stars; null in the modes
  /// without stars.
  late final RuledTank? _ruled = switch (widget.mode) {
    Mode.challenge => _challenge,
    Mode.daily || Mode.archive => dailyTank(widget.toy, _day!),
    Mode.free || Mode.lab => null,
  };

  /// The day of the daily tank, also of one gone by; null in the other modes. It
  /// stays when midnight passes on this screen.
  late final int? _day = widget.mode == Mode.daily
      ? dayKey(widget.clock())
      : widget.pastDay;
  late final String _key = _challenge?.key ?? widget.mode.keyOf(widget.toy);

  /// How a coin gets in, until the player has finished a round of free play or
  /// a daily tank of it.
  bool get _coinHint =>
      widget.toy == Toy.coins &&
      !widget.store.records.bestSeconds.containsKey(
        Mode.free.keyOf(Toy.coins),
      ) &&
      !widget.store.daily.done.containsKey(Toy.coins.name);
  late final TankGame game = TankGame(
    switch (widget.mode) {
      Mode.free => TankConfig.free(widget.toy),
      Mode.daily || Mode.archive || Mode.challenge => _ruled!.tank,
      Mode.lab => labTank(widget.toy, labSetupOf(widget.toy, widget.store)),
    },
    skin: _skin,
    decor: decorOf(widget.toy, widget.store),
    saved: _saved,
    onPress: () {
      // Called before the pump takes the press, so none yet means that this
      // one begins the round.
      if (game.sim.presses == 0) {
        widget.analytics.roundStarted(
          widget.toy.name,
          widget.mode.name,
          challenge: _challenge?.id,
        );
      }
      _feedback.press();
    },
    onEmpty: _feedback.pumpEmpty,
    onHit: _feedback.hit,
    onNearMiss: _feedback.nearMiss,
    onLand: (allDone) => allDone
        ? _feedback.done()
        : _feedback.score(game.scored.value / game.sim.pieces.length),
    onStep: (dt) {
      _feedback.pump(
        dt,
        jets: [for (final pump in game.sim.pumps) pump.jet],
        push: game.sim.push,
      );
      _awaitResult(dt);
    },
  );

  /// The unfinished round, unless it was played on another day: two days can
  /// have the same tank.
  Map<String, dynamic>? get _saved {
    final round = widget.store.rounds.unfinished[_key];
    return round?['day'] == _day ? round : null;
  }

  late final AppLifecycleListener _lifecycle;
  final _result = ValueNotifier<RoundResult?>(null);
  Set<Enum> _opened = const {};

  /// The result of a finished round while the bubbles after its last piece
  /// still have the tank to themselves, and for how many seconds more.
  RoundResult? _nextResult;
  double _bubblesFor = 0;

  /// After the daily tank of today, the streak up to its day.
  int? _streak;

  /// The stars of the round on screen: those it can still earn, or has earned
  /// once it is done. 0 in the modes without stars.
  int get _stars =>
      _ruled?.stars(presses: game.sim.presses, broken: game.sim.broken) ?? 0;

  /// [_stars] when last looked at.
  int _starsBefore = 0;

  /// The round that was started over, while that can still be undone.
  Map<String, dynamic>? _undoRound;
  Timer? _undoTimer;

  @override
  void initState() {
    super.initState();
    Session.recording = true;
    game.done.addListener(() {
      if (!game.done.value) return;
      Session.rounds++;
      _keep(null);
      _finish();
    });
    _starsBefore = _stars;
    game.tally.addListener(() {
      if (_stars < _starsBefore) _feedback.locked();
      _starsBefore = _stars;
    });
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        // Not once this screen is closing: the player has left the round.
        final open = ModalRoute.of(context)?.isActive ?? false;
        if (state != AppLifecycleState.resumed && open) _leave(playing: true);
      },
    );
  }

  void _finish() {
    final store = widget.store;
    final challenge = _challenge;
    final had = openLooks(store);
    final (records, result) = compareWithRecords(
      store.records,
      _key,
      seconds: game.sim.time,
      presses: game.sim.presses,
    );
    widget.analytics.roundDone(
      widget.toy.name,
      widget.mode.name,
      seconds: result.seconds,
      pumps: result.presses,
      challenge: challenge?.id,
      stars: _ruled == null ? null : _stars,
    );
    if (_day case final day?) {
      store.daily = store.daily.withStars(
        earnStars(store.daily.stars, Daily.keyOf(widget.toy.name, day), _stars),
      );
    }
    if (widget.mode == Mode.daily) {
      _finishDay(_day!);
    } else if (widget.mode == Mode.free) {
      store.records = records;
    }
    store.progress = store.progress.copyWith(
      roundsDone: store.progress.roundsDone + 1,
      stars: challenge == null
          ? null
          : earnStars(store.progress.stars, challenge.id, _stars),
    );
    _opened = openLooks(store).difference(had);
    _nextResult = result;
    _bubblesFor = Motion.finale.inMilliseconds / 1000;
  }

  /// Brings the card up when it is time. Called with the frames of the tank,
  /// which stand still while the app is away.
  void _awaitResult(double dt) {
    final sim = game.sim;
    // Left with its last piece falling, a round is over before that lands.
    final falling = sim.done && sim.landed < sim.pieces.length;
    if (_nextResult == null || falling) return;
    _bubblesFor -= dt;
    if (_bubblesFor > 0) return;
    _result.value = _nextResult;
    _nextResult = null;
  }

  void _finishDay(int day) {
    final store = widget.store;
    final toy = widget.toy.name;
    final again = store.daily.has(toy, day);
    if (!again) store.daily = store.daily.finish(toy, day);
    final streak = _streak = streakOn(day, store.daily.done);
    if (!again) widget.analytics.dailyDone(toy, streak: streak);
  }

  /// Stores [round] as the unfinished round of this toy and mode, or of this
  /// challenge; null forgets it.
  void _keep(Map<String, dynamic>? round, {bool playing = false}) {
    widget.store.rounds = widget.store.rounds.put(
      _key,
      round == null ? null : {...round, 'day': ?_day},
      playing: playing ? _key : null,
    );
  }

  /// The round is over once the last piece has scored, even if it still falls.
  void _endIfDone() {
    if (game.sim.done) game.done.value = true;
  }

  /// The app leaves the foreground ([playing]) or this screen closes. Not done
  /// in [dispose]: the game's sim is gone by then.
  void _leave({required bool playing}) {
    game.letGo();
    _feedback.stopPump();
    _endIfDone();
    if (!game.done.value) _keep(game.sim.save(), playing: playing);
  }

  void _restart() {
    _feedback.tap();
    _endIfDone();
    final sim = game.sim;
    final old = sim.done || sim.presses == 0 ? null : sim.save();
    _play(null);
    _offerUndo(old);
  }

  void _undo() {
    _feedback.tap();
    _play(_undoRound);
    _offerUndo(null);
  }

  /// Replaces the round on screen with [round], or with a new one.
  void _play(Map<String, dynamic>? round) {
    // The stars that an undone round had lost are not lost just now.
    _starsBefore = 0;
    game.restart(round);
    _starsBefore = _stars;
    _nextResult = _result.value = null;
    _keep(round);
  }

  void _offerUndo(Map<String, dynamic>? round) {
    _undoTimer?.cancel();
    _undoTimer = round == null
        ? null
        : Timer(PlayBarTokens.undoFor, () => _offerUndo(null));
    setState(() => _undoRound = round);
  }

  /// From the tap until the share sheet has closed.
  bool _sharing = false;

  Future<void> _share(RoundResult result, Rect origin) async {
    if (_sharing) return;
    _sharing = true;
    _feedback.tap();
    widget.analytics.shared(widget.toy.name, widget.mode.name);
    final challenge = _challenge;
    try {
      final png = await drawShareImage(
        context,
        game,
        shareLines(
          AppLocalizations.of(context),
          MaterialLocalizations.of(context),
          widget.toy,
          result,
          day: _day,
          streak: _streak,
          challenge: challenge == null ? null : (challenge, _stars),
          lab: widget.mode == Mode.lab,
        ),
      );
      // The player may have left or started over meanwhile.
      if (!mounted ||
          !(ModalRoute.of(context)?.isActive ?? false) ||
          _result.value != result) {
        return;
      }
      await widget.share(png, origin);
    } catch (e) {
      debugPrint('The result was not shared: $e');
      if (mounted) {
        showNotice(context, AppLocalizations.of(context).shareFailed);
      }
    } finally {
      _sharing = false;
    }
  }

  /// To the shelf, or to the page that the round was opened from: the
  /// challenges, Tank Lab or the past tanks.
  void _back() {
    _feedback.tap();
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _undoTimer?.cancel();
    Session.recording = false;
    debugPrint('H6 ${Session.frameSummary} · rounds ${Session.rounds}');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    game.reduceMotion = reduceMotionOf(context, widget.store);
    final canUndo = _undoRound != null;
    final ruled = _ruled;
    return Scaffold(
      backgroundColor: _skin.caseColor,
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
                        tooltip: switch (widget.mode) {
                          Mode.free || Mode.daily => l10n.backToShelf,
                          Mode.challenge => l10n.backToChallenges,
                          Mode.lab => l10n.backToLab,
                          Mode.archive => l10n.backToArchive,
                        },
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.ink,
                        ),
                        onPressed: _back,
                      ),
                      // Very large text shrinks to the room there is.
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              if (switch (widget.mode) {
                                    Mode.daily => (Icons.today, l10n.dailyTank),
                                    Mode.lab => (Icons.science, l10n.tankLab),
                                    Mode.archive => (
                                      Icons.calendar_month,
                                      MaterialLocalizations.of(context)
                                          .formatFullDate(dateOf(_day!)),
                                    ),
                                    _ => null,
                                  }
                                  case (final icon, final name)?) ...[
                                Icon(
                                  icon,
                                  size: DailyTokens.icon,
                                  color: AppColors.ink,
                                  semanticLabel: name,
                                ),
                                const SizedBox(width: Space.sm),
                              ],
                              ValueListenableBuilder(
                                valueListenable: game.scored,
                                builder: (_, scored, _) => Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    '$scored / ${game.sim.pieces.length}',
                                    semanticsLabel: l10n.countOf(
                                      scored,
                                      game.sim.pieces.length,
                                    ),
                                    style: AppText.heading,
                                  ),
                                ),
                              ),
                              if (ruled != null) StarTally(game, ruled),
                              if (widget.mode == Mode.free)
                                MedalTally(game, widget.toy),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: canUndo ? l10n.undo : l10n.startOver,
                        icon: Icon(
                          canUndo ? Icons.undo : Icons.refresh,
                          color: AppColors.ink,
                        ),
                        onPressed: canUndo ? _undo : _restart,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PopScope(
                    onPopInvokedWithResult: (didPop, _) {
                      if (!didPop) return;
                      // Read first: leaving ends a round whose last piece
                      // still falls, and that is no time for an ad.
                      final onResult = _result.value != null;
                      _leave(playing: false);
                      // Not on a screen that slides away.
                      _nextResult = null;
                      // Two modes are for owners of Pro, also for one who has
                      // just lost it.
                      if (onResult &&
                          widget.mode != Mode.lab &&
                          widget.mode != Mode.archive) {
                        widget.ads.showInterstitial();
                      }
                    },
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        TankView(game, backdrop: _backdrop),
                        Column(
                          children: [
                            if (ruled != null) RuleCard(game, ruled),
                            if (_coinHint)
                              StartCard(
                                game,
                                title: l10n.coinHint,
                                line: l10n.coinHintHow,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            ValueListenableBuilder(
              valueListenable: _result,
              builder: (_, result, _) => result == null
                  ? const SizedBox.shrink()
                  : CustomSingleChildLayout(
                      delegate: const _OverTank(),
                      child: ResultCard(
                        result,
                        mode: widget.mode,
                        streak: _streak,
                        ruled: ruled == null ? null : (ruled, _stars),
                        medal: widget.mode == Mode.free
                            ? medalFor(widget.toy, result.presses)
                            : null,
                        opened: _opened,
                        reduceMotion: game.reduceMotion,
                        onShare: (origin) => _share(result, origin),
                        onAgain: _restart,
                        onLeave: _back,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Places the result card in the middle of the tank. Only one that is higher
/// than the tank covers some of the play bar and of the pumps.
class _OverTank extends SingleChildLayoutDelegate {
  const _OverTank();

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    const bar = PlayBarTokens.height;
    final tank = TankGame.tankIn(Size(size.width, size.height - bar));
    final room = size - childSize as Offset;
    final top = bar + tank.center.dy - childSize.height / 2;
    return Offset(room.dx / 2, top.clamp(0, room.dy));
  }

  @override
  bool shouldRelayout(_OverTank old) => false;
}
