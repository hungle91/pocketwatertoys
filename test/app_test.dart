import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketwatertoys/app/album.dart';
import 'package:pocketwatertoys/app/archive.dart';
import 'package:pocketwatertoys/app/challenges.dart';
import 'package:pocketwatertoys/app/medals.dart';
import 'package:pocketwatertoys/app/pro.dart';
import 'package:pocketwatertoys/app/result.dart';
import 'package:pocketwatertoys/app/share.dart';
import 'package:pocketwatertoys/app/settings.dart';
import 'package:pocketwatertoys/app/skin_case.dart';
import 'package:pocketwatertoys/app/skins.dart';
import 'package:pocketwatertoys/app/tank_lab.dart';
import 'package:pocketwatertoys/app/tank_view.dart';
import 'package:pocketwatertoys/app/tutorial.dart';
import 'package:pocketwatertoys/app/tutorial_game.dart';
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/daily.dart';
import 'package:pocketwatertoys/game/lab.dart';
import 'package:pocketwatertoys/game/medals.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/game/tank_sim.dart';
import 'package:pocketwatertoys/l10n/app_localizations_en.dart';
import 'package:pocketwatertoys/main.dart';
import 'package:pocketwatertoys/services/ads.dart';
import 'package:pocketwatertoys/services/analytics.dart';
import 'package:pocketwatertoys/services/feedback.dart' as app;
import 'package:pocketwatertoys/services/purchases.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:pocketwatertoys/theme/backdrops.dart';
import 'package:pocketwatertoys/theme/decors.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:pocketwatertoys/theme/stickers.dart';
import 'package:pocketwatertoys/theme/tokens.dart';
import 'package:pocketwatertoys/theme/toy_art.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_ads.dart';
import 'fake_analytics.dart';
import 'fake_billing.dart';
import 'fake_output.dart';

final l10n = AppLocalizationsEn();
final back = const DefaultMaterialLocalizations().backButtonTooltip;
final pegs = freeRings.pegs, hoops = freeHoops.hoops;

/// A hoops round with one ball in a net, two presses and some time played.
Map<String, Object?> hoopsRound() {
  final sim = TankSim(freeHoops);
  sim.pieces.first.body.setTransform(
    Vector2(hoops[0].x, hoops[0].y - 1.3),
    const Rot.identity(),
  );
  sim.press(0);
  sim.release(0);
  sim.press(1);
  for (var i = 0; i < 120; i++) {
    sim.step(1 / 60);
  }
  final round = sim.save();
  sim.dispose();
  return round;
}

final seen = jsonEncode({'v': 1, 'tutorialSeen': true});

/// Storage left by an app that was closed in [round].
void closedIn(Map<String, Object?> round) =>
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'progress': seen,
          'rounds': jsonEncode({
            'v': 1,
            'playing': 'hoops.free',
            'unfinished': {'hoops.free': round},
          }),
        });

extension on WidgetTester {
  /// Starts the app as a new process would, on what is in storage. The day and
  /// the ad rules read the time from [clock].
  Future<Store> launch({
    FakeOutput? output,
    FakeBilling? billing,
    FakeAds? sdk,
    FakeAnalytics? statistics,
    ShareImage? share,
    DateTime Function() clock = DateTime.now,
    Size size = const Size(360, 640),
  }) async {
    view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(const SizedBox());
    final store = (await runAsync(() async {
      await pumpEventQueue();
      return Store.load();
    }))!;
    final analytics = Analytics(
      store,
      statistics ?? FakeAnalytics(),
      collect: true,
    );
    await pumpWidget(
      PocketWaterToysApp(
        store: store,
        feedback: app.Feedback(store, output ?? FakeOutput()),
        purchases: Purchases(store, billing ?? FakeBilling(), analytics),
        ads: Ads(store, sdk ?? FakeAds(), analytics, clock: clock),
        analytics: analytics,
        share: share ?? (_, _) async => fail('shared without a tap'),
        clock: clock,
      ),
    );
    await pump();
    return store;
  }

  TankGame get game =>
      widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>)).game!;

  /// Taps a skin on the sheet, whose row scrolls.
  Future<void> tapSkin(String name) async {
    await ensureVisible(find.text(name));
    await pump();
    await tapAndWait(find.text(name));
  }

  Future<void> tapAndWait(Finder finder) async {
    // The two tiers of the shelf push its cards below a phone's screen. Only
    // there: on another page a button out of view is a fault.
    final onShelf = find.ancestor(
      of: finder,
      matching: find.byType(ShelfScreen),
    );
    if (finder.hitTestable().evaluate().isEmpty &&
        onShelf.evaluate().isNotEmpty) {
      await ensureVisible(finder);
      await pump();
    }
    await tap(finder);
    await pump();
    await pump(const Duration(seconds: 1));
  }

  /// Lets the game run for [seconds].
  Future<void> play(double seconds) async {
    for (var i = 0; i < seconds * 30; i++) {
      await pump(const Duration(milliseconds: 33));
    }
  }

  Lesson get lesson => (game as TutorialGame).lesson;

  /// Uses the pumps as the hints say, up to [hint] of the tutorial.
  Future<void> followTo(TutorialHint hint) async {
    final left = getBottomLeft(find.byType(TutorialScreen));
    final right = getBottomRight(find.byType(TutorialScreen));
    while (lesson.hint != hint) {
      final before = lesson.hint;
      switch (before) {
        case TutorialHint.hold || TutorialHint.stir:
          game.pointerDown(1, left);
        case TutorialHint.release:
          game.pointerUp(1);
        case TutorialHint.counter:
          game.pointerUp(1);
          game.pointerDown(2, right);
        default:
      }
      for (var i = 0; lesson.hint == before; i++) {
        expect(i, lessThan(90), reason: 'stuck at $before');
        await play(0.03);
      }
      expect(lesson.hint.index, before.index + 1);
      if (before == TutorialHint.counter) game.pointerUp(2);
    }
  }

  /// Loads the picture [asset], which takes real time.
  Future<void> loadPicture(String asset) => runAsync(
    () => precacheImage(AssetImage(asset), element(find.byType(ToyCase).first)),
  );

  /// Puts a ring on a peg and waits for it to land.
  Future<void> landRing() async {
    game.sim.pieces.first.body.setTransform(
      Vector2(pegs[0].x, pegs[0].base + 0.5),
      const Rot.identity(),
    );
    await play(3);
  }

  Future<void> lifecycle(AppLifecycleState state) async {
    binding.handleAppLifecycleStateChanged(state);
    await pump();
  }
}

final proSkins = Skin.values.where((skin) => skin.isPro).length;

void main() {
  setUpAll(initializeForge2D);

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'progress': seen});
  });

  testWidgets('closed in a round, the app opens in that round', (tester) async {
    final round = hoopsRound();
    closedIn(round);

    var store = await tester.launch();
    expect(find.byType(PlayScreen), findsOneWidget);
    expect(tester.game.config.toy, Toy.hoops);
    expect(tester.game.sim.presses, 2);
    expect(tester.game.sim.time, round['time']);
    expect(find.text('1 / 8'), findsOneWidget);

    // The clock waits for a press, and Back leads to the shelf.
    await tester.pump(const Duration(seconds: 1));
    expect(tester.game.sim.time, round['time']);
    await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
    expect(find.byType(PlayScreen), findsNothing);
    expect(find.text(l10n.shelfSubtitle), findsOneWidget);
    expect(store.rounds.playing, isNull);
    expect(store.rounds.unfinished['hoops.free']!['presses'], 2);

    // Closed on the shelf, it opens on the shelf, and the toy keeps its round.
    store = await tester.launch();
    expect(find.byType(PlayScreen), findsNothing);
    await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
    expect(tester.game.sim.presses, 2);
    expect(find.text('1 / 8'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a round stored without its tank gives way to a new round', (
    tester,
  ) async {
    closedIn(hoopsRound()..remove('config'));

    await tester.launch();
    expect(find.byType(PlayScreen), findsOneWidget);
    expect(tester.game.sim.presses, 0);
    expect(find.text('0 / 8'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving the foreground stores the round and lets go', (
    tester,
  ) async {
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    final store = await tester.launch();
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    expect(store.rounds.unfinished, isEmpty);

    final game = tester.game;
    game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.sim.pumps[0].held, isTrue);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      await tester.lifecycle(state);
      expect(game.sim.pumps[0].held, isFalse);
      expect(store.rounds.playing, 'rings.free');
      expect(store.rounds.unfinished['rings.free']!['presses'], 1);
    }
    final time = game.sim.time;

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      await tester.lifecycle(state);
    }
    await tester.pump(const Duration(seconds: 1));
    expect(game.sim.time, time);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('starting over or finishing forgets the round', (tester) async {
    final store = await tester.launch();
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    await tester.lifecycle(AppLifecycleState.inactive);
    await tester.lifecycle(AppLifecycleState.resumed);
    expect(store.rounds.unfinished, contains('rings.free'));

    await tester.tap(find.byTooltip(l10n.startOver));
    expect(store.rounds.unfinished, isEmpty);
    expect(store.rounds.playing, isNull);

    await tester.lifecycle(AppLifecycleState.inactive);
    await tester.lifecycle(AppLifecycleState.resumed);
    expect(store.rounds.unfinished, contains('rings.free'));
    tester.game.done.value = true;
    await tester.pump(Motion.finale);
    expect(store.rounds.unfinished, isEmpty);

    // Nothing is stored for a finished round, and the shelf counts it.
    await tester.lifecycle(AppLifecycleState.inactive);
    await tester.lifecycle(AppLifecycleState.resumed);
    await tester.tapAndWait(find.text(l10n.toShelf));
    expect(store.rounds.unfinished, isEmpty);
    expect(find.text(Session.summary), findsNothing);
    await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
    await tester.scrollUntilVisible(find.text(Session.summary), 100);
    expect(
      tester.getTopLeft(find.text(Session.summary)).dy,
      greaterThan(tester.getBottomLeft(find.text(l10n.settingStatistics)).dy),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('starting over can be undone', (tester) async {
    closedIn(hoopsRound());
    final store = await tester.launch();
    final game = tester.game;
    game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
    await tester.pump(const Duration(milliseconds: 33));
    final before = game.sim.save();
    expect(before['presses'], 3);

    await tester.tap(find.byTooltip(l10n.startOver));
    await tester.pump(const Duration(milliseconds: 4900));
    expect(find.text('0 / 8'), findsOneWidget);
    expect(game.sim.presses, 0);
    expect(find.byTooltip(l10n.startOver), findsNothing);

    await tester.tap(find.byTooltip(l10n.undo));
    final after = game.sim.save();
    expect(after['time'], before['time']);
    expect(after['presses'], 3);
    for (final (i, piece) in (after['pieces']! as List).indexed) {
      final was = (before['pieces']! as List)[i];
      expect(piece['x'], closeTo(was['x'], 1e-5));
      expect(piece['y'], closeTo(was['y'], 1e-5));
      expect(piece['angle'], closeTo(was['angle'], 1e-5));
      expect(piece['scored'], was['scored']);
    }
    expect(store.rounds.unfinished['hoops.free']!['presses'], 3);

    // The clock waits for a press, and the button starts over again.
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('1 / 8'), findsOneWidget);
    expect(game.sim.time, before['time']);
    expect(find.byTooltip(l10n.startOver), findsOneWidget);
    expect(find.byTooltip(l10n.undo), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('five seconds after starting over the old round is gone', (
    tester,
  ) async {
    closedIn(hoopsRound());
    await tester.launch();
    await tester.tap(find.byTooltip(l10n.startOver));
    await tester.pump(const Duration(milliseconds: 4900));
    expect(find.byTooltip(l10n.undo), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip(l10n.undo), findsNothing);

    // A round without a press leaves nothing to undo.
    await tester.tapAndWait(find.byTooltip(l10n.startOver));
    expect(find.byTooltip(l10n.undo), findsNothing);
    expect(find.text('0 / 8'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving after starting over gives up the old round', (
    tester,
  ) async {
    closedIn(hoopsRound());
    final store = await tester.launch();
    await tester.tapAndWait(find.byTooltip(l10n.startOver));
    await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
    expect(store.rounds.unfinished['hoops.free']!['presses'], 0);

    await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
    expect(find.text('0 / 8'), findsOneWidget);
    expect(find.byTooltip(l10n.undo), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('playing a round is heard and felt', (tester) async {
    final output = FakeOutput();
    await tester.launch(output: output);
    const tap = [(15, 60)], score = [(40, 170)], done = [(80, 255), (80, 255)];

    await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
    expect(output.beats, [tap]);

    // Held until it is empty: bubbles and a rumble, then a hiss.
    final game = tester.game;
    game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
    await tester.pump(const Duration(milliseconds: 33));
    await tester.pump(const Duration(milliseconds: 33));
    expect(output.bubbling[0], greaterThan(0));
    expect(output.beats, hasLength(2));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(output.sounds, [app.Sound.pumpEmpty]);
    game.pointerUp(1);

    // One ball in a net scores.
    output.beats.clear();
    void drop(int ball, int hoop) => game.sim.pieces[ball].body.setTransform(
      Vector2(hoops[hoop].x, hoops[hoop].y - 1.3),
      const Rot.identity(),
    );
    drop(0, 0);
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(output.beats, contains(equals(score)));
    expect(output.hits, isNotEmpty);
    expect(output.sounds, contains(app.Sound.score));
    expect(output.sounds, isNot(contains(app.Sound.done)));

    // The last one ends the round, and only that is heard.
    for (final piece in game.sim.pieces) {
      piece.scored = piece.landed = true;
    }
    final last = game.sim.pieces[1];
    last.scored = last.landed = false;
    drop(1, 1);
    output.sounds.clear();
    output.beats.clear();
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(output.sounds, [app.Sound.done]);
    expect(output.beats, [done]);

    output.beats.clear();
    await tester.tapAndWait(find.text(l10n.playAgain));
    await tester.tapAndWait(find.byTooltip(l10n.startOver));
    await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
    expect(output.beats, [tap, tap, tap]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shelf, round, result and back, with the records kept', (
    tester,
  ) async {
    /// Ends the hoops round on screen: the last ball falls into a net.
    Future<void> finish(double seconds, int presses) async {
      final sim = tester.game.sim
        ..time = seconds
        ..presses = presses;
      for (final piece in sim.pieces.skip(1)) {
        piece.scored = piece.landed = true;
      }
      sim.pieces.first.body.setTransform(
        Vector2(hoops[0].x, hoops[0].y - 1.3),
        const Rot.identity(),
      );
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
    }

    var store = await tester.launch();
    await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
    expect(find.byType(ResultCard), findsNothing);
    await finish(42.34, 31);
    expect(find.text(l10n.resultStats(42.3, 31)), findsOneWidget);
    expect(find.text(l10n.resultBestSeconds(42.3)), findsOneWidget);
    expect(find.text(l10n.resultBestPresses(31)), findsOneWidget);
    expect(find.text(l10n.newRecord), findsNothing);
    expect(store.progress.roundsDone, 1);

    // The pumps stay in reach below the card, and no longer count.
    final corner = tester.getBottomLeft(find.byType(PlayScreen));
    final finger = await tester.startGesture(corner + const Offset(9, -120));
    expect(tester.game.sim.pumps[0].held, isTrue);
    await finger.up();
    expect(tester.game.sim.presses, 31);

    // Slower with fewer presses: one record of the two.
    await tester.tapAndWait(find.text(l10n.playAgain));
    expect(find.byType(ResultCard), findsNothing);
    expect(find.byTooltip(l10n.undo), findsNothing);
    await finish(50, 20);
    expect(find.text(l10n.resultStats(50, 20)), findsOneWidget);
    expect(find.text(l10n.resultBestSeconds(42.3)), findsOneWidget);
    expect(find.text(l10n.resultBestPresses(20)), findsOneWidget);
    expect(find.text(l10n.newRecord), findsOneWidget);

    await tester.tapAndWait(find.text(l10n.toShelf));
    expect(find.byType(PlayScreen), findsNothing);
    expect(find.text(l10n.shelfSubtitle), findsOneWidget);

    store = await tester.launch();
    expect(store.records.bestSeconds, {'hoops.free': 42.3});
    expect(store.records.bestPresses, {'hoops.free': 20});
    expect(store.progress.roundsDone, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the result card waits for the bubbles of the last piece', (
    tester,
  ) async {
    final store = await tester.launch();
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    tester.game.done.value = true;
    // Kept at once, whatever happens to the app meanwhile.
    expect(store.progress.roundsDone, 1);
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.byType(ResultCard), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ResultCard), findsOneWidget);
    await tester.tapAndWait(find.text(l10n.playAgain));

    // A new round started meanwhile never gets the card of the old one.
    tester.game.done.value = true;
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAndWait(find.byTooltip(l10n.startOver));
    await tester.play(1);
    expect(find.byType(ResultCard), findsNothing);
    expect(tester.game.done.value, isFalse);
    expect(store.progress.roundsDone, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('away while the last piece falls, the player still sees it land '
      'and the bubbles before the card', (tester) async {
    final store = await tester.launch();
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    final game = tester.game, sim = game.sim;
    for (final piece in sim.pieces) {
      piece.scored = piece.landed = true;
    }
    sim.pieces.first.landed = false;
    sim.pieces.first.body.setTransform(
      Vector2(pegs[0].x, pegs[0].top - 0.5),
      const Rot.identity(),
    );
    await tester.pump(const Duration(milliseconds: 33));
    await tester.lifecycle(AppLifecycleState.inactive);
    await tester.lifecycle(AppLifecycleState.hidden);
    expect(store.progress.roundsDone, 1);
    await tester.pump(const Duration(minutes: 1));
    await tester.lifecycle(AppLifecycleState.inactive);
    await tester.lifecycle(AppLifecycleState.resumed);
    while (sim.landed < sim.pieces.length) {
      expect(find.byType(ResultCard), findsNothing);
      await tester.pump(const Duration(milliseconds: 33));
    }
    expect(game.bubbleCount, greaterThan(100));
    await tester.play(0.7);
    expect(find.byType(ResultCard), findsNothing);
    await tester.play(0.2);
    expect(find.byType(ResultCard), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (name, open) in [
    (
      'a round',
      (WidgetTester t) => t.tapAndWait(find.byIcon(Icons.trip_origin)),
    ),
    (
      'the tutorial',
      (WidgetTester t) async {
        await t.tapAndWait(find.byTooltip(l10n.settingsTitle));
        await t.tapAndWait(find.text(l10n.settingTutorial));
      },
    ),
  ]) {
    testWidgets('a near miss in $name is heard', (tester) async {
      final output = FakeOutput();
      await tester.launch(output: output);
      await open(tester);
      final sim = tester.game.sim;
      final ring = sim.pieces.first.body;
      output.beats.clear();
      while (sim.holdOn(0) < 0.7) {
        ring
          ..setTransform(
            Vector2(pegs[0].x, pegs[0].base + 0.5),
            const Rot.identity(),
          )
          ..linearVelocity = Vector2.zero();
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(output.sounds, isEmpty);
      ring.setTransform(Vector2(5.5, 8.3), const Rot.identity());
      await tester.play(1);
      expect(output.sounds, [app.Sound.nearMiss]);
      expect(output.beats, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('each score of a round sounds higher than the one before', (
    tester,
  ) async {
    final output = FakeOutput();
    await tester.launch(output: output);
    await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
    for (var ball = 0; ball < 3; ball++) {
      tester.game.sim.pieces[ball].body.setTransform(
        Vector2(hoops[ball % hoops.length].x, hoops[ball % hoops.length].y - 1),
        const Rot.identity(),
      );
      await tester.play(2);
    }
    final pitches = output.scorePitches;
    expect(pitches, hasLength(3));
    expect(pitches[0], greaterThan(1));
    expect(pitches[1], greaterThan(pitches[0]));
    expect(pitches[2], greaterThan(pitches[1]));
    await tester.pumpWidget(const SizedBox());
  });

  for (final (name, button) in [
    ('leaving', l10n.backToShelf),
    ('starting over', l10n.startOver),
  ]) {
    testWidgets('$name while the last piece falls still ends the round', (
      tester,
    ) async {
      final store = await tester.launch();
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      final sim = tester.game.sim..presses = 3;
      for (final piece in sim.pieces) {
        piece.scored = piece.landed = true;
      }
      sim.pieces.first.landed = false;
      sim.pieces.first.body.setTransform(
        Vector2(pegs[0].x, pegs[0].top - 0.5),
        const Rot.identity(),
      );
      await tester.pump(const Duration(milliseconds: 33));
      expect(find.text(l10n.resultTitle), findsNothing);
      final rounds = Session.rounds;
      await tester.tapAndWait(find.byTooltip(button));
      expect(find.text(l10n.resultTitle), findsNothing);
      expect(find.byTooltip(l10n.undo), findsNothing);
      expect(store.rounds.unfinished, isEmpty);
      expect(Session.rounds, rounds + 1);
      expect(store.progress.roundsDone, 1);
      expect(store.records.bestSeconds, contains('rings.free'));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a score is felt in full while a pump is held', (tester) async {
    final output = FakeOutput();
    await tester.launch(output: output);
    await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
    final game = tester.game;
    game.sim.pieces.first.body.setTransform(
      Vector2(hoops[0].x, hoops[0].y - 1.3),
      const Rot.identity(),
    );
    game.pointerDown(1, tester.getBottomRight(find.byType(PlayScreen)));
    const frame = Duration(milliseconds: 33);
    while (game.scored.value == 0) {
      await tester.pump(frame);
    }
    expect(game.sim.push, greaterThan(0));
    expect(output.beats.last, [(40, 170)]);

    // The beat lasts 40 ms: the rumble waits one more frame, not two.
    await tester.pump(frame);
    expect(output.beats.last, [(40, 170)]);
    await tester.pump(frame);
    expect(output.beats.last.single.$1, 120);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a second finger on a held pump is not another press', (
    tester,
  ) async {
    final output = FakeOutput(canVaryStrength: false);
    await tester.launch(output: output);
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    output.beats.clear();
    final corner = tester.getBottomLeft(find.byType(PlayScreen));
    tester.game
      ..pointerDown(1, corner)
      ..pointerDown(2, corner);
    expect(output.beats, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('closing the play screen silences the pumps', (tester) async {
    final output = FakeOutput();
    await tester.launch(output: output);
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    tester.game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
    await tester.pump(const Duration(milliseconds: 33));
    await tester.pump(const Duration(milliseconds: 33));
    expect(output.bubbling[0], greaterThan(0));

    // The system's Back, which is not a button of the app.
    output.beats.clear();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 33));
    expect(output.bubbling, [0, 0]);
    expect(output.beats, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the settings switches are saved and felt at once', (
    tester,
  ) async {
    final output = FakeOutput();
    var store = await tester.launch(output: output);
    const tap = [(15, 60)];
    await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
    expect(output.beats, [tap]);

    output.beats.clear();
    await tester.tapAndWait(find.text(l10n.settingSound));
    await tester.tapAndWait(find.text(l10n.settingReduceMotion));
    expect(store.settings.sound, isFalse);
    expect(store.settings.reduceMotion, isTrue);
    expect(output.beats, [tap, tap]);

    // Turned off it is not felt, turned on again it is.
    output.beats.clear();
    await tester.tapAndWait(find.text(l10n.settingHaptics));
    expect(store.settings.haptics, isFalse);
    expect(output.beats, isEmpty);
    await tester.tapAndWait(find.text(l10n.settingHaptics));
    expect(store.settings.haptics, isTrue);
    expect(output.beats, [tap]);
    await tester.tapAndWait(find.text(l10n.settingHaptics));

    await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
    expect(find.text(l10n.shelfSubtitle), findsOneWidget);

    store = await tester.launch();
    expect(store.settings.sound, isFalse);
    expect(store.settings.reduceMotion, isTrue);
    expect(store.settings.haptics, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (name, system, setting) in [
    ('the setting', FakeAccessibilityFeatures(), true),
    ('Android', FakeAccessibilityFeatures(disableAnimations: true), false),
    ('iOS', FakeAccessibilityFeatures(reduceMotion: true), false),
  ]) {
    testWidgets('reduced motion by $name halves the bubbles', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      /// Bubbles early in a hold of both pumps, and the most seen later.
      Future<(int, int)> bubbles() async {
        await tester.tapAndWait(find.byIcon(Icons.trip_origin));
        final game = tester.game;
        final screen = find.byType(PlayScreen);
        game
          ..pointerDown(1, tester.getBottomLeft(screen))
          ..pointerDown(2, tester.getBottomRight(screen) - const Offset(1, 1));
        var early = 0, most = 0;
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 33));
          if (i == 14) early = game.bubbleCount;
          if (game.bubbleCount > most) most = game.bubbleCount;
        }
        await tester.tap(find.byTooltip(l10n.startOver));
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
        return (early, most);
      }

      final store = await tester.launch();
      final (early, most) = await bubbles();
      expect(most, greaterThan(80));

      tester.platformDispatcher.accessibilityFeaturesTestValue = system;
      store.settings = store.settings.copyWith(reduceMotion: setting);
      final (fewEarly, fewMost) = await bubbles();
      expect(fewEarly, closeTo(early / 2, 2));
      expect(fewMost, lessThanOrEqualTo(80));
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final (name, system, setting, pops) in [
    ('no wish', FakeAccessibilityFeatures(), false, true),
    ('the setting', FakeAccessibilityFeatures(), true, false),
    (
      'Android',
      FakeAccessibilityFeatures(disableAnimations: true),
      false,
      false,
    ),
    ('iOS', FakeAccessibilityFeatures(reduceMotion: true), false, false),
  ]) {
    testWidgets('a new record pops on the result card unless motion is reduced '
        '($name)', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.platformDispatcher.accessibilityFeaturesTestValue = system;
      final store = await tester.launch();
      store
        ..settings = store.settings.copyWith(reduceMotion: setting)
        ..records = store.records.copyWith(bestSeconds: {'rings.free': 99});
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      tester.game.sim.time = 10;
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      final badge = find.text(l10n.newRecord);
      final sizes = <double>[];
      for (var i = 0; i < 50; i++) {
        sizes.add(tester.getRect(badge).width / tester.getSize(badge).width);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(sizes, pops ? contains(lessThan(0.5)) : everyElement(1));
      expect(sizes.last, 1);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('every button is big enough and has a name to read out', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Future<void> check() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    }

    void expectPumps() {
      for (final pump in [l10n.pumpLeft, l10n.pumpRight]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(pump)),
          isSemantics(isButton: true, hasTapAction: true),
        );
      }
    }

    final store = await tester.launch();
    store.progress = store.progress.copyWith(sessions: proCardSessions);
    await tester.pump();
    expect(
      tester.getSemantics(find.text(l10n.shelfPro)),
      isSemantics(
        label: '${l10n.pro}\n${l10n.shelfPro}',
        isButton: true,
        hasTapAction: true,
      ),
    );
    await check();

    await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
    await tester.tapSkin(l10n.skinGrape);
    expect(find.text(l10n.skinUnlock), findsOneWidget);
    await check();
    await tester.tapAt(const Offset(180, 1));
    await tester.play(1);

    await tester.tapAndWait(find.text(l10n.shelfPro));
    expect(find.text(l10n.proBuy(r'$3.99')), findsOneWidget);
    await check();
    await tester.tapAndWait(find.byTooltip(back));

    await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
    await check();

    await tester.tapAndWait(find.text(l10n.settingTutorial));
    await check();
    expectPumps();
    await tester.landRing();
    expect(find.text(l10n.tutorialDone), findsOneWidget);
    await check();
    await tester.tapAndWait(find.text(l10n.toShelf));

    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    await check();
    expectPumps();
    tester.game.done.value = true;
    await tester.play(1);
    expect(find.byType(ResultCard), findsOneWidget);
    await check();
    await tester.tapAndWait(find.text(l10n.toShelf));

    await tester.tapAndWait(find.text(l10n.today).first);
    await check();
    expect(find.bySemanticsLabel(l10n.dailyTank), findsOneWidget);
    tester.game.done.value = true;
    await tester.play(1);
    await check();
    await tester.tapAndWait(find.text(l10n.toShelf));
    await check();
    for (final label in [
      l10n.dailyTankDone(l10n.toyRings),
      l10n.dailyTankOf(l10n.toyHoops),
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(isButton: true, hasTapAction: true),
      );
    }

    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets('a screen reader works a pump until its air is gone', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final output = FakeOutput();
    await tester.launch(output: output);
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    final sim = tester.game.sim;
    final [left, right] = sim.pumps;
    void activate(String pump) =>
        tester.semantics.tap(find.semantics.byLabel(pump));

    activate(l10n.pumpRight);
    await tester.play(1);
    expect(right.held, isTrue);
    expect(left.held, isFalse);
    // Already held, so this is not another press.
    activate(l10n.pumpRight);
    await tester.play(1);
    expect(right.held, isFalse);
    expect(right.air, greaterThan(0));
    expect(sim.presses, 1);

    // A finger on the same pump keeps its hold.
    activate(l10n.pumpLeft);
    await tester.play(0.5);
    tester.game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
    await tester.play(2);
    expect(left.held, isTrue);
    expect(sim.presses, 2);
    tester.game.pointerUp(1);
    expect(left.held, isFalse);

    activate(l10n.pumpRight);
    expect(right.held, isTrue);
    await tester.lifecycle(AppLifecycleState.inactive);
    expect(right.held, isFalse);
    await tester.lifecycle(AppLifecycleState.resumed);

    // The tutorial takes it for a hold.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await tester.launch();
    expect(tester.lesson.hint, TutorialHint.hold);
    activate(l10n.pumpLeft);
    await tester.play(1.8);
    expect(tester.lesson.hint, TutorialHint.holdDone);

    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  testWidgets('a screen reader hears the count when it changes', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.launch();
    await tester.tapAndWait(find.byIcon(Icons.trip_origin));
    for (final count in ['0 of 10', '1 of 10']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(count)),
        isSemantics(isLiveRegion: true),
      );
      await tester.landRing();
    }
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });

  group('the third toy:', () {
    final wayIn = find.byIcon(Icons.phishing);
    final look = find.byTooltip(l10n.changeLook(l10n.toyFishing));
    String json(TankConfig tank) => jsonEncode(tank.toJson());

    Rect caseOf(WidgetTester tester, Toy toy) =>
        tester.getRect(find.byType(ToyCase).at(toy.index));

    /// How far the shelf is scrolled, and how far it can be.
    ScrollPosition shelf(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.ancestor(
            of: find.byType(ToyCase).first,
            matching: find.byType(Scrollable),
          ),
        )
        .position;

    Future<void> open(WidgetTester tester) => tester.tapAndWait(wayIn);

    /// Hooks the first fish on the first lure.
    void hook(WidgetTester tester) {
      final lure = freeFishing.lures.first;
      tester.game.sim.pieces.first.body.setTransform(
        Vector2(lure.x, lure.y + 0.1 - fishMouth),
        Rot.fromAngle(math.pi / 2),
      );
    }

    testWidgets('stands on a second tier on a phone with the fourth toy, '
        'below the first two and above the cards', (tester) async {
      await tester.launch();
      expect(caseOf(tester, Toy.hoops).top, caseOf(tester, Toy.rings).top);
      expect(
        caseOf(tester, Toy.fishing).top,
        greaterThan(tester.getRect(find.text(l10n.today).first).bottom),
      );
      expect(caseOf(tester, Toy.coins).top, caseOf(tester, Toy.fishing).top);
      for (final (above, below) in [
        (Toy.rings, Toy.fishing),
        (Toy.hoops, Toy.coins),
      ]) {
        expect(caseOf(tester, below).left, caseOf(tester, above).left);
      }
      expect(
        tester.getRect(find.text(l10n.challenges)).top,
        greaterThan(tester.getRect(look).bottom),
      );

      // Part of the toy shows, as a sign that the shelf goes on. Its button
      // and the cards are below the screen, and the shelf scrolls to them.
      final card = find.text(l10n.challenges);
      expect(wayIn.hitTestable(), findsOneWidget);
      expect(look.hitTestable(), findsNothing);
      expect(card.hitTestable(), findsNothing);
      await tester.drag(find.byType(ToyCase).first, const Offset(0, -400));
      await tester.pump();
      expect(shelf(tester).pixels, shelf(tester).maxScrollExtent);
      expect(card.hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    for (final (width, onFirst) in [
      (320.0, 2),
      (487.0, 2),
      (488.0, 3),
      (639.0, 3),
      (640.0, 4),
    ]) {
      testWidgets('a screen $width wide has $onFirst toys on its first '
          'tier', (tester) async {
        await tester.launch(size: Size(width, 800));
        final first = caseOf(tester, Toy.rings).top;
        for (final toy in Toy.values) {
          expect(
            caseOf(tester, toy).top,
            toy.index < onFirst ? first : greaterThan(first),
            reason: toy.name,
          );
        }
        if (onFirst == 3) {
          // Evenly: as far from the glass as from each other. And a toy
          // alone on its tier stands in the middle.
          final gap = caseOf(tester, Toy.rings).left;
          expect(width - caseOf(tester, Toy.fishing).right, closeTo(gap, 0.01));
          expect(caseOf(tester, Toy.coins).center.dx, width / 2);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('all four stand side by side where the screen is wide '
        'enough', (tester) async {
      await tester.launch(size: const Size(700, 800));
      expect(caseOf(tester, Toy.coins).top, caseOf(tester, Toy.rings).top);
      expect(caseOf(tester, Toy.coins).right, lessThan(700));
      // Evenly: as far from the glass as from each other.
      final gap = caseOf(tester, Toy.rings).left;
      expect(700 - caseOf(tester, Toy.coins).right, closeTo(gap, 0.01));
      expect(shelf(tester).maxScrollExtent, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('and the fourth have a daily tank, a Tank Lab and past tanks '
        'as the first two', (tester) async {
      await tester.launch();
      expect(find.byType(ToyCase), findsNWidgets(4));
      expect(find.text(l10n.today), findsNWidgets(4));
      expect(find.byType(LabButton), findsNWidgets(4));
      for (final toy in Toy.values) {
        expect(parsePastRoute(pastRoute(toy, 20270203)), (toy, 20270203));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a round is played to its result, with records of its own', (
      tester,
    ) async {
      var store = await tester.launch();
      await open(tester);
      expect(json(tester.game.config), json(freeFishing));
      expect(find.text('0 / 6'), findsOneWidget);

      final sim = tester.game.sim
        ..time = 42.34
        ..presses = 31;
      for (final piece in sim.pieces.skip(1)) {
        piece.scored = piece.landed = true;
      }
      hook(tester);
      // Hooked, but not at the lid yet.
      await tester.play(0.7);
      expect(sim.done, isTrue);
      expect(find.byType(ResultCard), findsNothing);
      await tester.play(2);
      expect(find.text(l10n.resultStats(42.3, 31)), findsOneWidget);
      expect(find.text(l10n.resultBestSeconds(42.3)), findsOneWidget);

      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      store = await tester.launch();
      expect(store.records.bestSeconds, {'fishing.free': 42.3});
      expect(store.records.bestPresses, {'fishing.free': 31});
      expect(store.progress.roundsDone, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('closed in its round, the app opens in that round', (
      tester,
    ) async {
      await tester.launch();
      await open(tester);
      hook(tester);
      await tester.play(3);
      expect(find.text('1 / 6'), findsOneWidget);
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);

      final store = await tester.launch();
      expect(store.rounds.playing, 'fishing.free');
      expect(find.byType(PlayScreen), findsOneWidget);
      expect(find.text('1 / 6'), findsOneWidget);
      expect(tester.game.sim.pieces.first.landed, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('its look is changed with the whole toy above the sheet, and '
        'the shelf goes back down after it', (tester) async {
      var store = await tester.launch();
      // Down to its button, as a player does, but not to the end.
      final reach = shelf(tester).maxScrollExtent, at = reach - 40;
      shelf(tester).jumpTo(at);
      await tester.pump();
      expect(look.hitTestable(), findsOneWidget);
      await tester.tapAndWait(look);
      // The shelf starts to move a frame after the sheet.
      await tester.pump(const Duration(seconds: 1));
      expect(shelf(tester).pixels, greaterThan(reach));
      expect(
        tester.getRect(find.byType(BottomSheet)).top,
        greaterThanOrEqualTo(caseOf(tester, Toy.fishing).bottom),
      );
      Skin worn() => tester
          .widgetList<ToyCase>(find.byType(ToyCase))
          .elementAt(Toy.fishing.index)
          .skin;
      expect(worn(), Skin.sunny);
      await tester.tapAndWait(find.text(l10n.skinBubblegum));
      expect(worn(), Skin.bubblegum);

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(shelf(tester).maxScrollExtent, reach);
      expect(shelf(tester).pixels, at);

      store = await tester.launch();
      expect(store.settings.skins, {'fishing': 'bubblegum'});
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('on a phone tall enough for both tiers nothing jumps when the '
        'sheet opens or closes', (tester) async {
      await tester.launch(size: const Size(360, 1100));
      expect(shelf(tester).maxScrollExtent, 0);
      final before = caseOf(tester, Toy.rings);
      await tester.tap(look);
      // The first frame of the sheet: the shelf has room, and has not moved.
      await tester.pump();
      expect(caseOf(tester, Toy.rings), before);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.getRect(find.byType(BottomSheet)).top,
        greaterThanOrEqualTo(caseOf(tester, Toy.fishing).bottom),
      );

      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(caseOf(tester, Toy.rings), before);
      expect(shelf(tester).maxScrollExtent, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a toy on the first tier stays where it is for its sheet, '
        'unless the shelf was scrolled past it', (tester) async {
      await tester.launch();
      final look = find.byTooltip(l10n.changeLook(l10n.toyHoops));
      final before = caseOf(tester, Toy.hoops);
      await tester.tapAndWait(look);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(caseOf(tester, Toy.hoops), before);
      expect(shelf(tester).pixels, 0);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      // Its top is above the shelf, its button still in view.
      shelf(tester).jumpTo(100);
      await tester.pump();
      expect(look.hitTestable(), findsOneWidget);
      await tester.tapAndWait(look);
      await tester.pump(const Duration(seconds: 1));
      // Only as far as the top of the toy: the 12 above it stay out of view.
      expect(shelf(tester).pixels, closeTo(12, 0.01));
      expect(caseOf(tester, Toy.hoops).top, before.top - 12);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(shelf(tester).pixels, 100);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the fourth toy:', () {
    final wayIn = find.byIcon(Icons.savings);
    String json(TankConfig tank) => jsonEncode(tank.toJson());

    /// Stands the first coin on the slot of the first bank.
    void drop(WidgetTester tester) {
      final bank = freeCoins.banks.first;
      tester.game.sim.pieces.first.body.setTransform(
        Vector2(bank.x, bank.y + coinTip),
        Rot.fromAngle(math.pi / 2),
      );
    }

    testWidgets('a round is played to its result, with records of its own', (
      tester,
    ) async {
      var store = await tester.launch();
      await tester.tapAndWait(wayIn);
      expect(json(tester.game.config), json(freeCoins));
      expect(find.text('0 / 8'), findsOneWidget);

      final sim = tester.game.sim
        ..time = 42.34
        ..presses = 31;
      for (final piece in sim.pieces.skip(1)) {
        piece.scored = piece.landed = true;
      }
      drop(tester);
      // In the slot, but not at the bottom of the bank yet.
      await tester.play(0.4);
      expect(sim.done, isTrue);
      expect(find.byType(ResultCard), findsNothing);
      await tester.play(2);
      expect(find.text(l10n.resultStats(42.3, 31)), findsOneWidget);
      expect(find.text(l10n.resultBestSeconds(42.3)), findsOneWidget);

      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      store = await tester.launch();
      expect(store.records.bestSeconds, {'coins.free': 42.3});
      expect(store.records.bestPresses, {'coins.free': 31});
      expect(store.progress.roundsDone, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('closed in its round, the app opens in that round', (
      tester,
    ) async {
      await tester.launch();
      await tester.tapAndWait(wayIn);
      drop(tester);
      await tester.play(3);
      expect(find.text('1 / 8'), findsOneWidget);
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);

      final store = await tester.launch();
      expect(store.rounds.playing, 'coins.free');
      expect(find.byType(PlayScreen), findsOneWidget);
      expect(find.text('1 / 8'), findsOneWidget);
      expect(tester.game.sim.pieces.first.landed, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('says how a coin gets in, below the rule if there is one, '
        'until a round of free play or a daily tank is finished', (
      tester,
    ) async {
      DateTime clock() => DateTime(2027, 1, 10, 12);
      final hint = find.text(l10n.coinHint);
      final store = await tester.launch(
        clock: clock,
        billing: FakeBilling()..owned = Ownership.owned,
      );
      await tester.pump();
      final ways = [
        wayIn,
        find.text(l10n.today).at(Toy.coins.index),
        find.byTooltip(l10n.tankLabOf(l10n.toyCoins)),
      ];
      Future<void> check(Matcher hinted) async {
        for (final way in ways) {
          await tester.tapAndWait(way);
          final inLab = find.byType(LabScreen).evaluate().isNotEmpty;
          if (inLab) await tester.tapAndWait(find.text(l10n.tutorialPlay));
          expect(hint, hinted);
          if (find.byType(RuleCard).evaluate().isNotEmpty &&
              hinted == findsOneWidget) {
            expect(
              tester.getRect(hint).top,
              greaterThan(tester.getRect(find.byType(RuleCard)).bottom),
            );
          }
          if (inLab) await tester.tapAndWait(find.byTooltip(l10n.backToLab));
          await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
        }
      }

      await check(findsOneWidget);
      final notYet = store.daily;
      store.daily = notYet.finish(Toy.coins.name, 20270109);
      await check(findsNothing);
      store
        ..daily = notYet
        ..records = store.records.copyWith(bestSeconds: {'coins.free': 99});
      await check(findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('wears bubblegum until another skin is picked for it', (
      tester,
    ) async {
      await tester.launch();
      expect(
        tester
            .widgetList<ToyCase>(find.byType(ToyCase))
            .elementAt(Toy.coins.index)
            .skin,
        Skin.bubblegum,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the daily tank', () {
    late DateTime now;
    DateTime clock() => now;
    setUp(() => now = DateTime(2027, 1, 10, 20));

    final done = find.byIcon(Icons.check_circle);
    Finder today(Toy toy) => find.text(l10n.today).at(toy.index);
    String json(TankConfig tank) => jsonEncode(tank.toJson());

    /// One short press.
    Future<void> press(WidgetTester tester) async {
      tester.game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
      await tester.pump(const Duration(milliseconds: 33));
      tester.game.pointerUp(1);
      await tester.pump(const Duration(milliseconds: 33));
    }

    Future<void> finish(WidgetTester tester) async {
      tester.game.sim
        ..time = 12.34
        ..presses = 9;
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
    }

    testWidgets('opens from the shelf with one tap, for each toy', (
      tester,
    ) async {
      await tester.launch(clock: clock);
      for (final toy in Toy.values) {
        await tester.tapAndWait(today(toy));
        expect(json(tester.game.config), json(dailyTank(toy, 20270110).tank));
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('is ticked once finished, and keeps the streak instead of '
        'records', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'progress': seen,
            'daily': jsonEncode({
              'v': 1,
              'done': {
                'hoops': [20270108, 20270109],
              },
            }),
          });
      final statistics = FakeAnalytics();
      var store = await tester.launch(clock: clock, statistics: statistics);
      expect(find.text(l10n.streak(2)), findsOneWidget);
      expect(find.text(l10n.shelfSubtitle), findsNothing);
      expect(done, findsNothing);

      await tester.tapAndWait(today(Toy.rings));
      tester.game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
      await tester.pump(const Duration(milliseconds: 33));
      tester.game.pointerUp(1);
      await finish(tester);
      expect(find.text(l10n.resultStats(12.3, 9)), findsOneWidget);
      expect(find.text(l10n.streak(3)), findsOneWidget);
      expect(find.text(l10n.resultBestSeconds(12.3)), findsNothing);
      expect(find.text(l10n.resultBestPresses(9)), findsNothing);
      expect(store.records.bestSeconds, isEmpty);
      expect(store.records.bestPresses, isEmpty);
      expect(store.progress.roundsDone, 1);

      // Again on the same day: the streak stays, and the day is not sent again.
      await tester.tapAndWait(find.text(l10n.playAgain));
      expect(
        json(tester.game.config),
        json(dailyTank(Toy.rings, 20270110).tank),
      );
      await finish(tester);
      expect(find.text(l10n.streak(3)), findsOneWidget);
      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(done, findsOneWidget);
      expect(find.text(l10n.streak(3)), findsOneWidget);

      await tester.tapAndWait(today(Toy.hoops));
      await finish(tester);
      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(done, findsNWidgets(2));
      expect(statistics.lines, [
        'round_start {toy: rings, mode: daily}',
        'round_done {toy: rings, mode: daily, seconds: 12.3, pumps: 9, stars: 3}',
        'daily_done {toy: rings, streak: 3}',
        'round_done {toy: rings, mode: daily, seconds: 12.3, pumps: 9, stars: 3}',
        'round_done {toy: hoops, mode: daily, seconds: 12.3, pumps: 9, stars: 3}',
        'daily_done {toy: hoops, streak: 3}',
      ]);

      store = await tester.launch(clock: clock);
      expect(done, findsNWidgets(2));
      expect(store.daily.has('rings', 20270110), isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('says its rule and its goal until the first press, and then '
        'counts the stars it can still earn', (tester) async {
      now = DateTime(2027, 1, 11, 20);
      final output = FakeOutput();
      await tester.launch(clock: clock, output: output);
      await tester.tapAndWait(today(Toy.rings));
      final ruled = dailyTank(Toy.rings, 20270111);
      expect(ruled.rule, Rule.pressLimit);
      expect(find.text(l10n.challengePressLimit(115)), findsOneWidget);
      expect(find.text(l10n.challengeGoal('★★★', 70)), findsOneWidget);

      await press(tester);
      expect(find.byType(HintCard), findsNothing);
      for (final (before, text, stars, lost) in [
        (69, '70 / 70', 3, 0),
        (70, '71 / 115', 2, 1),
        (115, null, 1, 2),
      ]) {
        tester.game.sim.presses = before;
        await press(tester);
        expect(tester.widget<Stars>(find.byType(Stars)).count, stars);
        expect(
          output.sounds.where((s) => s == app.Sound.locked),
          hasLength(lost),
        );
        if (text != null) {
          expect(find.text(text), findsOneWidget);
        } else {
          expect(find.byIcon(Icons.touch_app), findsNothing);
        }
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('keeps the streak with one star, and its stars only grow', (
      tester,
    ) async {
      now = DateTime(2027, 1, 11, 20);
      var store = await tester.launch(clock: clock);
      await tester.tapAndWait(today(Toy.rings));
      final RuledTank(:goal, :tank) = dailyTank(Toy.rings, 20270111);
      for (final (presses, earned, kept) in [
        (tank.pressLimit! + 1, 1, 1),
        (goal, 3, 3),
        (goal + 1, 2, 3),
      ]) {
        tester.game.sim.presses = presses - 1;
        await press(tester);
        expect(tester.game.sim.broken, earned == 1);
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        await tester.pump(const Duration(seconds: 1));
        final card = find.byType(ResultCard);
        for (final (icon, count) in [
          (Icons.check, earned),
          (Icons.close, 3 - earned),
        ]) {
          expect(
            find.descendant(of: card, matching: find.byIcon(icon)),
            findsNWidgets(count),
          );
        }
        expect(find.text(l10n.starForGoal(goal)), findsOneWidget);
        expect(find.text(l10n.streak(1)), findsOneWidget);
        expect(store.daily.stars, {'rings.20270111': kept});
        await tester.tapAndWait(find.text(l10n.playAgain));
      }
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(done, findsOneWidget);
      // Only the stars of the challenges open a backdrop or a decor.
      expect(store.progress.stars, isEmpty);
      expect(find.text('0 / 96'), findsOneWidget);

      store = await tester.launch(clock: clock);
      expect(store.daily.starsOf('rings', 20270111), 3);
      expect(store.daily.starsOf('hoops', 20270111), 0);
    });

    testWidgets('finished after midnight counts for its own day', (
      tester,
    ) async {
      now = DateTime(2027, 1, 10, 23, 50);
      final statistics = FakeAnalytics();
      final store = await tester.launch(clock: clock, statistics: statistics);
      await tester.tapAndWait(today(Toy.hoops));
      now = DateTime(2027, 1, 11, 0, 5);
      await tester.tapAndWait(find.byTooltip(l10n.startOver));
      expect(
        json(tester.game.config),
        json(dailyTank(Toy.hoops, 20270110).tank),
      );
      await finish(tester);
      expect(find.text(l10n.streak(1)), findsOneWidget);
      expect(statistics.lines, contains('daily_done {toy: hoops, streak: 1}'));
      expect(store.daily.done, {
        'hoops': {20270110},
      });

      // The shelf is on the new day: a new tank, and the streak still stands.
      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(done, findsNothing);
      expect(find.text(l10n.streak(1)), findsOneWidget);
      await tester.tapAndWait(today(Toy.hoops));
      expect(
        json(tester.game.config),
        json(dailyTank(Toy.hoops, 20270111).tank),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('gives way to the next day while the app was away', (
      tester,
    ) async {
      final store = await tester.launch(clock: clock);
      store.daily = store.daily.finish('rings', 20270110);
      await tester.pump();
      expect(done, findsOneWidget);
      for (final (day, streak) in [(11, l10n.streak(1)), (12, null)]) {
        await tester.lifecycle(AppLifecycleState.inactive);
        now = DateTime(2027, 1, day, 8);
        await tester.lifecycle(AppLifecycleState.resumed);
        expect(done, findsNothing);
        expect(find.text(streak ?? l10n.shelfSubtitle), findsOneWidget);
      }
    });

    testWidgets('closed in its round, the app opens on it that day only', (
      tester,
    ) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await tester.launch(clock: clock);
      await tester.tapAndWait(today(Toy.rings));
      tester.game.sim.presses = 4;
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);

      await tester.launch(clock: clock);
      expect(find.byType(PlayScreen), findsOneWidget);
      expect(tester.game.sim.presses, 4);
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);

      now = DateTime(2027, 1, 11, 8);
      await tester.launch(clock: clock);
      expect(find.byType(PlayScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      await tester.tapAndWait(today(Toy.rings));
      expect(tester.game.sim.presses, 0);
      expect(
        json(tester.game.config),
        json(dailyTank(Toy.rings, 20270111).tank),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('of another day does not bring back an old round, even on the '
        'same tank', (tester) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      now = DateTime(2030, 8, 15, 8);
      await tester.launch(clock: clock);
      await tester.tapAndWait(today(Toy.rings));
      final tank = json(tester.game.config);
      tester.game.sim.presses = 4;
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);

      now = DateTime(2030, 9, 6, 8);
      await tester.launch(clock: clock);
      expect(find.byType(PlayScreen), findsNothing);
      await tester.tapAndWait(today(Toy.rings));
      expect(json(tester.game.config), tank);
      expect(tester.game.sim.presses, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('and free play each keep their unfinished round', (
      tester,
    ) async {
      final store = await tester.launch(clock: clock);
      final free = find.byIcon(Icons.trip_origin);
      for (final (way, presses) in [(free, 3), (today(Toy.rings), 5)]) {
        await tester.tapAndWait(way);
        tester.game.sim.presses = presses;
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      }
      expect(store.rounds.unfinished.keys, ['rings.free', 'rings.daily']);
      for (final (way, presses) in [(free, 3), (today(Toy.rings), 5)]) {
        await tester.tapAndWait(way);
        expect(tester.game.sim.presses, presses);
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('left while the last piece falls, is ticked on the shelf', (
      tester,
    ) async {
      await tester.launch(clock: clock);
      await tester.tapAndWait(today(Toy.rings));
      final sim = tester.game.sim;
      for (final piece in sim.pieces) {
        piece.scored = piece.landed = true;
      }
      sim.pieces.first.landed = false;
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(done, findsOneWidget);
      expect(find.text(l10n.streak(1)), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('Coin Drop says how a coin gets in, until the first press and '
      'only before its first finished round', (tester) async {
    Future<void> open() async {
      final coins = find.byType(ToyCase).at(Toy.coins.index);
      await tester.ensureVisible(coins);
      await tester.tapAndWait(coins);
    }

    final store = await tester.launch();
    await open();
    expect(find.text(l10n.coinHint), findsOneWidget);
    expect(find.text(l10n.coinHintHow), findsOneWidget);
    expect(find.byType(HintCard).hitTestable(), findsNothing);
    tester.game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
    await tester.pump(const Duration(milliseconds: 33));
    tester.game.pointerUp(1);
    await tester.pump(const Duration(milliseconds: 33));
    expect(find.byType(HintCard), findsNothing);

    // A new round says it again.
    await tester.tapAndWait(find.byTooltip(l10n.startOver));
    expect(find.text(l10n.coinHint), findsOneWidget);
    await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

    store.records = store.records.copyWith(bestSeconds: {'coins.free': 60});
    await open();
    expect(find.byType(HintCard), findsNothing);
    await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

    // The other toys have no such card.
    await tester.ensureVisible(find.byType(ToyCase).first);
    await tester.tapAndWait(find.byType(ToyCase).first);
    expect(find.byType(HintCard), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  group('medals:', () {
    Medal? shown(WidgetTester tester, Type place) => tester
        .widgetList<MedalMark>(
          find.descendant(
            of: find.byType(place),
            matching: find.byType(MedalMark),
          ),
        )
        .singleOrNull
        ?.medal;

    /// One short press.
    Future<void> press(WidgetTester tester) async {
      tester.game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
      await tester.pump(const Duration(milliseconds: 33));
      tester.game.pointerUp(1);
      await tester.pump(const Duration(milliseconds: 33));
    }

    testWidgets('the presses count up to the best medal the round can still '
        'earn, and a lost one makes no sound', (tester) async {
      final semantics = tester.ensureSemantics();
      final output = FakeOutput();
      await tester.launch(output: output);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      expect(find.text('0 / 100'), findsOneWidget);
      for (final (most, next, medal, name) in [
        (100, 130, Medal.gold, l10n.medalGold),
        (130, 200, Medal.silver, l10n.medalSilver),
        (200, null, Medal.bronze, l10n.medalBronze),
      ]) {
        tester.game.sim.presses = most - 1;
        await press(tester);
        expect(find.text('$most / $most'), findsOneWidget);
        expect(shown(tester, MedalTally), medal);
        expect(
          tester.getSemantics(find.bySemanticsLabel(name)),
          isSemantics(isLiveRegion: true),
        );
        await press(tester);
        if (next != null) {
          expect(find.text('${most + 1} / $next'), findsOneWidget);
        }
      }
      expect(shown(tester, MedalTally), isNull);
      expect(find.byIcon(Icons.touch_app), findsNothing);
      expect(output.sounds, isNot(contains(app.Sound.locked)));
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets('the result card has the medal of the round, and the shelf the '
        'best one of each toy', (tester) async {
      final semantics = tester.ensureSemantics();
      var store = await tester.launch();
      ToyCase toyCase(int toy) =>
          tester.widget<ToyCase>(find.byType(ToyCase).at(toy));
      expect(shown(tester, ShelfScreen), isNull);
      for (final (presses, medal, best) in [
        (96, null, null),
        (95, Medal.bronze, Medal.bronze),
        (45, Medal.gold, Medal.gold),
        (60, Medal.silver, Medal.gold),
        (96, null, Medal.gold),
      ]) {
        await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
        tester.game.sim.presses = presses;
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        expect(shown(tester, ResultCard), medal, reason: '$presses presses');
        for (final (of, number, name) in [
          (Medal.gold, '1', l10n.medalGold),
          (Medal.silver, '2', l10n.medalSilver),
          (Medal.bronze, '3', l10n.medalBronze),
        ]) {
          for (final text in [number, name]) {
            expect(
              find.descendant(
                of: find.byType(ResultCard),
                matching: find.text(text),
              ),
              of == medal ? findsOneWidget : findsNothing,
            );
          }
        }
        await tester.tapAndWait(find.text(l10n.toShelf));
        expect(shown(tester, ShelfScreen), best, reason: '$presses presses');
        expect(toyCase(1).medal, best);
      }
      // It is kept.
      store = await tester.launch();
      expect(store.records.bestPresses, {'hoops.free': 45});
      expect(shown(tester, ShelfScreen), Medal.gold);
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('${l10n.toyHoops}\n${l10n.medalGold}'),
        ),
        isSemantics(isButton: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel(l10n.toyRings)),
        isSemantics(isButton: true),
      );
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });

    testWidgets('a round goes on with its own medal after an undo and after '
        'leaving, and keeps it when left while the last piece falls', (
      tester,
    ) async {
      final store = await tester.launch();
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      tester.game.sim.presses = 100;
      await press(tester);
      expect(find.text('101 / 130'), findsOneWidget);

      await tester.tapAndWait(find.byTooltip(l10n.startOver));
      expect(find.text('0 / 100'), findsOneWidget);
      expect(shown(tester, MedalTally), Medal.gold);
      await tester.tapAndWait(find.byTooltip(l10n.undo));
      expect(find.text('101 / 130'), findsOneWidget);
      expect(shown(tester, MedalTally), Medal.silver);

      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(shown(tester, ShelfScreen), isNull);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      expect(find.text('101 / 130'), findsOneWidget);
      expect(shown(tester, MedalTally), Medal.silver);

      final sim = tester.game.sim;
      for (final piece in sim.pieces) {
        piece.scored = piece.landed = true;
      }
      sim.pieces.first.landed = false;
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(store.records.bestPresses, {'rings.free': 101});
      expect(shown(tester, ShelfScreen), Medal.silver);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the other modes have none', (tester) async {
      final now = DateTime(2027, 2, 10);
      final store = await tester.launch(
        billing: FakeBilling()..owned = Ownership.owned,
        clock: () => now,
      );
      await tester.pump();
      for (final (mode, way) in [
        (Mode.daily, [find.text(l10n.today).first]),
        (Mode.challenge, [find.text(l10n.challenges), find.text('1').first]),
        (
          Mode.lab,
          [
            find.byTooltip(l10n.tankLabOf(l10n.toyRings)),
            find.widgetWithText(FilledButton, l10n.tutorialPlay),
          ],
        ),
        (
          Mode.archive,
          [
            find.byTooltip(l10n.archive),
            find.widgetWithText(FilledButton, l10n.toyRings),
          ],
        ),
      ]) {
        for (final step in way) {
          await tester.tapAndWait(step);
        }
        expect(tester.widget<PlayScreen>(find.byType(PlayScreen)).mode, mode);
        expect(find.byType(MedalMark), findsNothing);
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        expect(find.byType(ResultCard), findsOneWidget);
        expect(find.byType(MedalMark), findsNothing);
        for (var page = 0; page < way.length; page++) {
          await tester.tapAndWait(find.byIcon(Icons.arrow_back));
        }
        expect(find.byType(MedalMark), findsNothing);
      }
      expect(store.records.bestPresses, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('challenges:', () {
    Challenge byId(String id) => challenges.singleWhere((c) => c.id == id);
    int starsLeft(WidgetTester tester) =>
        tester.widget<Stars>(find.byType(Stars)).count;

    /// Storage of a player with these stars, closed in the round [playing].
    void saved({
      Map<String, int> stars = const {},
      String? playing,
      Map<String, Object?> unfinished = const {},
      int sessions = 1,
    }) => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'progress': jsonEncode({
            'v': 1,
            'tutorialSeen': true,
            'sessions': sessions,
            'stars': stars,
          }),
          'rounds': jsonEncode({
            'v': 1,
            'playing': playing,
            'unfinished': unfinished,
          }),
        });

    /// From the page with the challenges. The number of a tile is in every
    /// group, and the groups are in the order of the toys.
    Future<void> open(WidgetTester tester, String id) async {
      final [toy, number] = id.split('.');
      final tile = find.text(number).at(Toy.values.byName(toy).index);
      await tester.ensureVisible(tile);
      await tester.tapAndWait(tile);
      expect(find.byType(PlayScreen), findsOneWidget);
    }

    /// One short press.
    Future<void> press(WidgetTester tester) async {
      tester.game.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
      await tester.pump(const Duration(milliseconds: 33));
      tester.game.pointerUp(1);
      await tester.pump(const Duration(milliseconds: 33));
    }

    Future<void> finish(WidgetTester tester, {required int presses}) async {
      tester.game.sim
        ..time = 12.34
        ..presses = presses;
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      expect(find.byType(ResultCard), findsOneWidget);
    }

    void put(WidgetTester tester, int piece, double x, double y) => tester
        .game
        .sim
        .pieces[piece]
        .body
        .setTransform(Vector2(x, y), const Rot.identity());

    /// The same for a fish or a coin, on end.
    void stand(WidgetTester tester, int piece, double x, double y) => tester
        .game
        .sim
        .pieces[piece]
        .body
        .setTransform(Vector2(x, y), Rot.fromAngle(math.pi / 2));

    /// The marks of the three lines of the result card.
    List<bool> marks(WidgetTester tester) => [
      for (final icon in tester.widgetList<Icon>(
        find.descendant(
          of: find.byType(ResultCard),
          matching: find.byType(Icon),
        ),
      ))
        if (icon.icon == Icons.check || icon.icon == Icons.close)
          icon.icon == Icons.check,
    ];

    testWidgets('two taps from the shelf open each one, and Back leads over '
        'the page with all of them', (tester) async {
      await tester.launch();
      await tester.tapAndWait(find.text(l10n.challenges));
      for (final challenge in challenges) {
        await open(tester, challenge.id);
        expect(tester.game.config, same(challenge.tank));
        await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
        expect(find.byType(PlayScreen), findsNothing);
        expect(find.byType(ChallengesScreen), findsOneWidget);
      }
      await open(tester, 'hoops.2');
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ChallengesScreen), findsOneWidget);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.byType(ChallengesScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('wears the skin of its toy', (tester) async {
      final store = await tester.launch();
      pickSkin(store, Toy.hoops, Skin.bubblegum);
      await tester.tapAndWait(find.text(l10n.challenges));
      await open(tester, 'hoops.1');
      expect(tester.game.skin, Skin.bubblegum);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('stars are kept, only grow, and are counted on the page and '
        'on the shelf', (tester) async {
      saved(stars: {'rings.2': 1, 'gone.1': 3});
      await tester.launch();
      expect(find.text('1 / 96'), findsOneWidget);
      await tester.tapAndWait(find.text(l10n.challenges));
      expect(find.text('1 / 24'), findsOneWidget);
      expect(find.text('0 / 24'), findsNWidgets(3));

      final goal = byId('rings.3').goal;
      await open(tester, 'rings.3');
      await finish(tester, presses: goal);
      await tester.tapAndWait(find.text(l10n.playAgain));
      await finish(tester, presses: goal + 1);
      await tester.tapAndWait(find.text(l10n.toChallenges).last);
      expect(find.text('4 / 24'), findsOneWidget);
      await open(tester, 'hoops.8');
      await finish(tester, presses: byId('hoops.8').goal + 1);
      await tester.tapAndWait(find.text(l10n.toChallenges).last);

      final store = await tester.launch();
      expect(store.progress.stars, {
        'rings.2': 1,
        'gone.1': 3,
        'rings.3': 3,
        'hoops.8': 2,
      });
      expect(find.text('6 / 96'), findsOneWidget);
      await tester.tapAndWait(find.text(l10n.challenges));
      expect(find.text('4 / 24'), findsOneWidget);
      expect(find.text('2 / 24'), findsOneWidget);
      expect(
        [for (final s in tester.widgetList<Stars>(find.byType(Stars))) s.count],
        [
          ...[0, 1, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2],
          for (var i = 0; i < 16; i++) 0,
        ],
      );
    });

    for (final (id, rule) in [
      ('rings.2', l10n.challengeColorRings),
      ('hoops.2', l10n.challengeColorHoops),
      ('rings.1', l10n.challengePressLimit(115)),
      ('rings.3', l10n.challengeBalance(2)),
      ('rings.6', l10n.challengeBalance(1)),
      ('hoops.3', l10n.challengeNarrow(70)),
      ('fishing.2', l10n.challengeColorFishing),
      ('coins.2', l10n.challengeColorCoins),
      ('coins.3', l10n.challengeBalanceCoins(2)),
      ('coins.6', l10n.challengeBalanceCoins(1)),
    ]) {
      testWidgets('$id says its rule until the first press, and a broken rule '
          'costs two stars but not the round', (tester) async {
        final challenge = byId(id);
        final output = FakeOutput();
        await tester.launch(output: output);
        await tester.tapAndWait(find.text(l10n.challenges));
        await open(tester, id);
        final goal = find.text(l10n.challengeGoal('★★★', challenge.goal));
        expect(find.text(rule), findsOneWidget);
        expect(goal, findsOneWidget);
        // Coin Drop also says how a coin gets in.
        expect(
          find.byType(HintCard),
          findsNWidgets(challenge.tank.toy == Toy.coins ? 2 : 1),
        );
        expect(find.byType(HintCard).hitTestable(), findsNothing);
        expect(starsLeft(tester), 3);

        await press(tester);
        expect(find.text(rule), findsNothing);
        expect(goal, findsNothing);
        expect(find.text('1 / ${challenge.goal}'), findsOneWidget);
        expect(starsLeft(tester), 3);
        expect(output.sounds, isNot(contains(app.Sound.locked)));

        final tank = challenge.tank;
        switch (challenge.rule) {
          case Rule.pressLimit || Rule.narrow:
            tester.game.sim.presses = tank.pressLimit!;
            await press(tester);
          case Rule.color when tank.toy == Toy.hoops:
            final wrong = tank.hoops.firstWhere(
              (h) => h.color != tank.pieceColors.first,
            );
            put(tester, 0, wrong.x, wrong.y - 1.3);
          case Rule.color when tank.toy == Toy.fishing:
            final wrong = tank.lures.firstWhere(
              (l) => l.color != tank.pieceColors.first,
            );
            stand(tester, 0, wrong.x, wrong.y - fishMouth);
          case Rule.color when tank.toy == Toy.coins:
            final wrong = tank.banks.firstWhere(
              (b) => b.color != tank.pieceColors.first,
            );
            stand(tester, 0, wrong.x, wrong.y + coinTip);
          case Rule.color:
            final wrong = tank.pegs.firstWhere(
              (p) => p.color != tank.pieceColors.first,
            );
            put(tester, 0, wrong.x, wrong.base + 0.5);
          case Rule.balance when tank.toy == Toy.coins:
            final Bank(:x, :y) = tank.banks.first;
            for (var i = 0; i <= tank.balance!; i++) {
              stand(tester, i, x, y + coinTip);
              await tester.play(1);
            }
          case Rule.balance:
            final peg = tank.pegs.first;
            for (var i = 0; i <= tank.balance!; i++) {
              put(tester, i, peg.x, peg.base + 0.4 + 0.4 * i);
            }
        }
        await tester.play(3);
        expect(tester.game.sim.broken, isTrue);
        expect(starsLeft(tester), 1);
        expect(output.sounds.where((s) => s == app.Sound.locked), hasLength(1));
        // No star depends on the presses any more.
        expect(find.byIcon(Icons.touch_app), findsNothing);

        // The round goes on: the pumps work, and nothing lies over the tank.
        final presses = tester.game.sim.presses;
        await press(tester);
        expect(tester.game.sim.presses, presses + 1);
        expect(find.byType(ResultCard), findsNothing);
        expect(tester.game.sim.done, isFalse);

        // Within the goal or not, a broken rule leaves the first star only.
        await finish(tester, presses: tester.game.sim.presses);
        expect(marks(tester), [true, false, false]);
        await tester.pump(const Duration(seconds: 1));
        await tester.tapAndWait(find.byTooltip(l10n.startOver));
        expect(find.text(rule), findsOneWidget);
        expect(starsLeft(tester), 3);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('the presses count up to the goal, then to the limit', (
      tester,
    ) async {
      final output = FakeOutput();
      await tester.launch(output: output);
      await tester.tapAndWait(find.text(l10n.challenges));
      await open(tester, 'rings.4');
      final Challenge(:goal, tank: TankConfig(pressLimit: limit!)) = byId(
        'rings.4',
      );
      int locked() => output.sounds.where((s) => s == app.Sound.locked).length;

      tester.game.sim.presses = goal - 1;
      await press(tester);
      expect(find.text('$goal / $goal'), findsOneWidget);
      expect((starsLeft(tester), locked()), (3, 0));
      await press(tester);
      expect(find.text('${goal + 1} / $limit'), findsOneWidget);
      expect((starsLeft(tester), locked()), (2, 1));

      tester.game.sim.presses = limit - 1;
      await press(tester);
      expect(find.text('$limit / $limit'), findsOneWidget);
      expect((starsLeft(tester), locked()), (2, 1));
      await press(tester);
      expect(find.textContaining('/ $limit'), findsNothing);
      expect(find.byIcon(Icons.touch_app), findsNothing);
      expect((starsLeft(tester), locked()), (1, 2));

      // Without a limit nothing depends on the presses beyond the goal.
      await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
      await open(tester, 'rings.5');
      tester.game.sim.presses = byId('rings.5').goal;
      await press(tester);
      expect(find.byIcon(Icons.touch_app), findsNothing);
      expect(starsLeft(tester), 2);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the result card has a line for each star and no records', (
      tester,
    ) async {
      final store = await tester.launch();
      final records = store.records;
      await tester.tapAndWait(find.text(l10n.challenges));
      await open(tester, 'rings.1');
      final Challenge(:goal, tank: TankConfig(pressLimit: limit!)) = byId(
        'rings.1',
      );
      for (final (i, (presses, stars)) in [
        (goal, 3),
        (goal + 1, 2),
        (limit + 1, 1),
      ].indexed) {
        tester.game.sim.presses = presses - 1;
        await press(tester);
        await finish(tester, presses: presses);
        expect(find.text(l10n.resultStats(12.3, presses)), findsOneWidget);
        for (final condition in [
          l10n.starForFinish,
          l10n.challengePressLimit(limit),
          l10n.starForGoal(goal),
        ]) {
          expect(find.text(condition), findsOneWidget);
        }
        expect(marks(tester), [for (var n = 0; n < 3; n++) n < stars]);
        expect(find.text(l10n.resultBestSeconds(12.3)), findsNothing);
        expect(find.text(l10n.newRecord), findsNothing);
        expect(find.text(l10n.streak(1)), findsNothing);
        expect(store.progress.roundsDone, i + 1);
        await tester.tapAndWait(find.text(l10n.playAgain));
      }
      expect(store.records, same(records));
      expect(store.records.bestSeconds, isEmpty);
      expect(store.daily.done, isEmpty);
      expect(store.progress.stars, {'rings.1': 3});
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a round undone after starting over keeps its lost stars, in '
        'silence', (tester) async {
      final output = FakeOutput();
      await tester.launch(output: output);
      await tester.tapAndWait(find.text(l10n.challenges));
      await open(tester, 'rings.1');
      tester.game.sim.presses = byId('rings.1').tank.pressLimit!;
      await press(tester);
      expect(starsLeft(tester), 1);

      output.sounds.clear();
      await tester.tapAndWait(find.byTooltip(l10n.startOver));
      expect(starsLeft(tester), 3);
      await tester.tapAndWait(find.byTooltip(l10n.undo));
      expect(starsLeft(tester), 1);
      expect(find.text(l10n.challengePressLimit(115)), findsNothing);
      expect(output.sounds, isNot(contains(app.Sound.locked)));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('each keeps its own unfinished round, and the app opens again '
        'in the one it was closed in', (tester) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      var store = await tester.launch();
      await tester.tapAndWait(find.text(l10n.challenges));
      await open(tester, 'rings.1');
      tester.game.sim.presses = 3;
      await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
      await open(tester, 'rings.4');
      expect(tester.game.sim.presses, 0);
      tester.game.sim.presses = byId('rings.4').tank.pressLimit!;
      await press(tester);
      expect(starsLeft(tester), 1);
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);
      expect(store.rounds.playing, 'challenge.rings.4');
      expect(store.rounds.unfinished.keys, [
        'challenge.rings.1',
        'challenge.rings.4',
      ]);

      store = await tester.launch();
      expect(find.byType(PlayScreen), findsOneWidget);
      expect(tester.game.config, same(byId('rings.4').tank));
      expect(tester.game.sim.presses, 116);
      expect(starsLeft(tester), 1);
      // Pumped already, so the rule is known.
      expect(find.text(l10n.challengePressLimit(115)), findsNothing);
      await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
      expect(find.byType(ChallengesScreen), findsOneWidget);
      await open(tester, 'rings.1');
      expect(tester.game.sim.presses, 3);
      await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a restored round loses its next star with the first press', (
      tester,
    ) async {
      final challenge = byId('rings.1');
      final sim = TankSim(challenge.tank)..presses = challenge.goal;
      saved(playing: challenge.key, unfinished: {challenge.key: sim.save()});
      sim.dispose();
      final output = FakeOutput();
      await tester.launch(output: output);
      expect(starsLeft(tester), 3);
      await press(tester);
      expect(starsLeft(tester), 2);
      expect(output.sounds, contains(app.Sound.locked));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('closed in one that is gone, the app opens on the shelf', (
      tester,
    ) async {
      saved(
        playing: 'challenge.gone.1',
        unfinished: {'challenge.gone.1': hoopsRound()},
      );
      await tester.launch();
      expect(find.byType(PlayScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
    });

    testWidgets('an interstitial comes on the way from the result card to the '
        'page, once for each visit of the shelf', (tester) async {
      saved();
      var now = DateTime(2026, 12, 28, 9);
      final sdk = FakeAds();
      await tester.launch(sdk: sdk, clock: () => now);
      now = now.add(const Duration(minutes: 3));
      await tester.tapAndWait(find.text(l10n.challenges));
      expect(find.byKey(FakeAds.banner), findsNothing);

      // In the middle of a round, and again from the result card.
      await open(tester, 'rings.1');
      await press(tester);
      await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
      await open(tester, 'rings.1');
      await finish(tester, presses: 9);
      await tester.tapAndWait(find.text(l10n.playAgain));
      expect(sdk.shown, isEmpty);

      await finish(tester, presses: 9);
      await tester.tapAndWait(find.text(l10n.toChallenges).last);
      expect(find.byType(ChallengesScreen), findsOneWidget);
      expect(sdk.shown, [FullScreenAd.interstitial]);

      // None is loaded away from the shelf.
      now = now.add(const Duration(minutes: 4));
      for (final shown in [1, 2]) {
        await open(tester, 'hoops.1');
        await finish(tester, presses: 9);
        await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
        expect(sdk.shown, hasLength(shown));
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
        await tester.tapAndWait(find.text(l10n.challenges));
        now = now.add(const Duration(minutes: 4));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('left while the last piece falls, it keeps its stars and shows '
        'no interstitial', (tester) async {
      saved();
      var now = DateTime(2026, 12, 28, 9);
      final sdk = FakeAds();
      final store = await tester.launch(sdk: sdk, clock: () => now);
      now = now.add(const Duration(minutes: 3));
      await tester.tapAndWait(find.text(l10n.challenges));
      await open(tester, 'rings.2');
      final sim = tester.game.sim..presses = byId('rings.2').goal;
      for (final piece in sim.pieces) {
        piece.scored = piece.landed = true;
      }
      sim.pieces.first.landed = false;
      await tester.tapAndWait(find.byTooltip(l10n.backToChallenges));
      expect(store.progress.stars, {'rings.2': 3});
      expect(store.rounds.unfinished, isEmpty);
      expect(find.text('3 / 24'), findsOneWidget);
      expect(sdk.loaded, contains(FullScreenAd.interstitial));
      expect(sdk.shown, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('statistics name the challenge and its stars', (tester) async {
      final statistics = FakeAnalytics();
      await tester.launch(statistics: statistics);
      await tester.tapAndWait(find.text(l10n.challenges));
      await open(tester, 'hoops.6');
      await press(tester);
      await finish(tester, presses: byId('hoops.6').goal + 1);
      expect(statistics.lines, [
        'round_start {toy: hoops, mode: challenge, challenge: hoops.6}',
        'round_done {toy: hoops, mode: challenge, seconds: 12.3, pumps: 61, '
            'challenge: hoops.6, stars: 2}',
      ]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('every button is big enough, and the stars are read out', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }

      saved(stars: {'rings.3': 2});
      await tester.launch();
      await check();
      expect(
        tester.getSemantics(find.text(l10n.challenges)),
        isSemantics(
          label: '${l10n.challenges}\n${l10n.starsOf(2, 96)}',
          isButton: true,
          hasTapAction: true,
        ),
      );

      await tester.tapAndWait(find.text(l10n.challenges));
      await check();
      final tile = find.bySemanticsLabel(
        'Challenge 3, Ring Toss, Keep the balance, 2 of 3 stars',
      );
      expect(
        tester.getSemantics(tile),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(
        find.bySemanticsLabel('${l10n.toyRings}\n${l10n.starsOf(2, 24)}'),
        findsOneWidget,
      );

      await tester.tapAndWait(tile);
      await check();
      final goal = byId('rings.3').goal;
      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            '${l10n.challengeBalance(2)}\n3 of 3 stars within $goal pumps',
          ),
        ),
        isSemantics(isLiveRegion: true),
      );
      tester.game.sim.presses = goal - 1;
      await press(tester);
      expect(find.bySemanticsLabel(l10n.pressesOf(goal, goal)), findsOneWidget);
      for (final stars in [3, 2]) {
        expect(
          tester.getSemantics(find.bySemanticsLabel(l10n.starsOf(stars, 3))),
          isSemantics(isLiveRegion: true),
        );
        await press(tester);
      }

      await finish(tester, presses: goal + 1);
      await tester.pump(const Duration(seconds: 1));
      await check();
      for (final (condition, mark) in [
        (l10n.starForFinish, l10n.starEarned),
        (l10n.challengeBalance(2), l10n.starEarned),
        (l10n.starForGoal(goal), l10n.starMissed),
      ]) {
        expect(find.bySemanticsLabel('$condition\n$mark'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });
  });

  group('Tank Lab:', () {
    Finder button(Toy toy) =>
        find.byTooltip(l10n.tankLabOf(toyName(l10n, toy)));

    Future<Store> launchAsOwner(
      WidgetTester tester, {
      FakeAnalytics? statistics,
      FakeAds? sdk,
    }) async {
      final store = await tester.launch(
        billing: FakeBilling()..owned = Ownership.owned,
        statistics: statistics,
        sdk: sdk,
      );
      await tester.pump();
      expect(store.pro, isTrue);
      return store;
    }

    Future<void> times(WidgetTester tester, int count, String button) async {
      for (var i = 0; i < count; i++) {
        await tester.tapAndWait(find.byTooltip(button));
      }
    }

    bool enabled(WidgetTester tester, String button) =>
        tester
            .widget<IconButton>(
              find.ancestor(
                of: find.byTooltip(button),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed !=
        null;

    /// The water, the pieces and the targets of the tank in play.
    (double, int, int) tank(WidgetTester tester) {
      final TankConfig(:waterDrag, :pieceCount, :targetCount) =
          tester.game.config;
      return (waterDrag, pieceCount, targetCount);
    }

    final play = find.widgetWithText(FilledButton, l10n.tutorialPlay);

    testWidgets('without Pro, the button on each toy leads to the Pro page', (
      tester,
    ) async {
      final store = await tester.launch();
      for (final toy in Toy.values) {
        expect(
          find.descendant(of: button(toy), matching: find.text(l10n.pro)),
          findsOneWidget,
        );
        await tester.tapAndWait(button(toy));
        expect(find.byType(LabScreen), findsNothing);
        expect(find.byType(ProScreen), findsOneWidget);
        await tester.tapAndWait(find.byTooltip(back));
        expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      }

      // Bought there, the same button opens it.
      await tester.tapAndWait(button(Toy.rings));
      await tester.tapAndWait(find.text(l10n.proBuy(r'$3.99')));
      expect(store.pro, isTrue);
      await tester.tapAndWait(find.byTooltip(back));
      expect(find.text(l10n.pro), findsNothing);
      await tester.tapAndWait(button(Toy.rings));
      expect(find.byType(LabScreen), findsOneWidget);
    });

    testWidgets('a tank is played as it was set, kept, and each toy has its '
        'own', (tester) async {
      await launchAsOwner(tester);
      await tester.tapAndWait(button(Toy.rings));
      await tester.tapAndWait(find.text(l10n.labThick));
      await times(tester, 4, l10n.labFewer(l10n.labRings));
      await times(tester, 1, l10n.labMore(l10n.labPegs));
      await tester.tapAndWait(play);
      expect(tank(tester), (LabWater.thick.drag, 6, 3));
      expect(find.text('0 / 6'), findsOneWidget);

      // Back leads to where it was set up, then to the shelf.
      await tester.tapAndWait(find.byTooltip(l10n.backToLab));
      expect(find.byType(LabScreen), findsOneWidget);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);

      for (final (toy, pieces) in [
        (Toy.hoops, 8),
        (Toy.fishing, 6),
        (Toy.coins, 8),
      ]) {
        await tester.tapAndWait(button(toy));
        await tester.tapAndWait(play);
        expect(tank(tester), (normalDrag, pieces, 3));
        await tester.tapAndWait(find.byTooltip(l10n.backToLab));
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      }

      // Free play has the tank it always had.
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      expect(tank(tester), (normalDrag, 10, 2));

      await launchAsOwner(tester);
      await tester.tapAndWait(button(Toy.rings));
      expect(find.text('6'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      await tester.tapAndWait(play);
      expect(tank(tester), (LabWater.thick.drag, 6, 3));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the buttons stop where a tank would no longer be valid', (
      tester,
    ) async {
      await launchAsOwner(tester);
      for (final (toy, pieces, targets, fewest, most) in [
        (Toy.rings, l10n.labRings, l10n.labPegs, 1, 10),
        (Toy.hoops, l10n.labBalls, l10n.labHoops, 2, 8),
        (Toy.fishing, l10n.labFish, l10n.labHooks, 1, 6),
        (Toy.coins, l10n.labCoins, l10n.labBanks, 1, 8),
      ]) {
        await tester.tapAndWait(button(toy));
        expect(find.text('$most'), findsOneWidget);
        expect(enabled(tester, l10n.labMore(pieces)), isFalse);
        await times(
          tester,
          3 - (toy == Toy.rings ? 2 : 3),
          l10n.labMore(targets),
        );
        expect(enabled(tester, l10n.labMore(targets)), isFalse);

        await times(tester, 3 - fewest, l10n.labFewer(targets));
        expect(enabled(tester, l10n.labFewer(targets)), isFalse);
        expect(enabled(tester, l10n.labMore(targets)), isTrue);
        // Two hoops hold four balls for sure, so the others go.
        final left = toy == Toy.hoops ? 4 : most;
        expect(find.text('$left'), findsOneWidget);
        expect(enabled(tester, l10n.labMore(pieces)), isFalse);

        await times(tester, left - 3, l10n.labFewer(pieces));
        expect(enabled(tester, l10n.labFewer(pieces)), isFalse);
        await tester.tapAndWait(play);
        expect(tank(tester), (normalDrag, 3, fewest));
        await tester.tapAndWait(find.byTooltip(l10n.backToLab));
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a finished round counts, but sets no record, and leads back '
        'without an ad', (tester) async {
      final statistics = FakeAnalytics();
      final sdk = FakeAds();
      final store = await launchAsOwner(
        tester,
        statistics: statistics,
        sdk: sdk,
      );
      store.progress = store.progress.copyWith(sessions: 9);
      await tester.tapAndWait(button(Toy.hoops));
      await tester.tapAndWait(play);
      tester.game.onPress!();
      tester.game.sim
        ..time = 42.3
        ..presses = 31;
      tester.game.done.value = true;
      await tester.play(1);

      expect(find.byType(ResultCard), findsOneWidget);
      expect(find.text(l10n.resultStats(42.3, 31)), findsOneWidget);
      expect(find.text(l10n.resultBestSeconds(42.3)), findsNothing);
      expect(find.text(l10n.resultBestPresses(31)), findsNothing);
      expect(store.records.bestSeconds, isEmpty);
      expect(store.records.bestPresses, isEmpty);
      expect(store.progress.roundsDone, 1);
      expect(statistics.lines, [
        'round_start {toy: hoops, mode: lab}',
        'round_done {toy: hoops, mode: lab, seconds: 42.3, pumps: 31}',
      ]);

      await tester.tapAndWait(find.text(l10n.backToLab));
      expect(find.byType(LabScreen), findsOneWidget);
      expect(store.ads.interstitials, 0);
      expect(store.rounds.unfinished, isEmpty);
    });

    testWidgets('no interstitial on the way back, even when Pro ends in its '
        'round and an ad is there from before', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'progress': '{"v":1,"tutorialSeen":true,"sessions":4}',
          });
      var now = DateTime(2026, 12, 30, 9);
      final sdk = FakeAds();
      final store = await tester.launch(sdk: sdk, clock: () => now);
      now = now.add(const Duration(minutes: 4));
      store.pro = true;
      await tester.pump();
      await tester.tapAndWait(button(Toy.rings));
      await tester.tapAndWait(play);
      store.pro = false;
      Future<void> finish() async {
        tester.game.done.value = true;
        await tester.play(1);
      }

      await finish();
      await tester.tapAndWait(find.text(l10n.backToLab));
      expect(find.byType(LabScreen), findsOneWidget);
      expect(sdk.shown, isEmpty);

      // The ad was there: free play shows it.
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      await finish();
      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(sdk.shown, [FullScreenAd.interstitial]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('its round is kept while the tank stays the same', (
      tester,
    ) async {
      final store = await launchAsOwner(tester);
      await tester.tapAndWait(button(Toy.rings));
      await tester.tapAndWait(play);
      tester.game.sim.presses = 4;
      await tester.tapAndWait(find.byTooltip(l10n.backToLab));
      expect(store.rounds.unfinished.keys, ['rings.lab']);
      await tester.tapAndWait(play);
      expect(tester.game.sim.presses, 4);

      await tester.tapAndWait(find.byTooltip(l10n.backToLab));
      await tester.tapAndWait(find.text(l10n.labThin));
      await tester.tapAndWait(play);
      expect(tank(tester), (LabWater.thin.drag, 10, 2));
      expect(tester.game.sim.presses, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('closed in its round, the app opens on it, but not once Pro is '
        'gone', (tester) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await launchAsOwner(tester);
      await tester.tapAndWait(button(Toy.hoops));
      await tester.tapAndWait(play);
      tester.game.sim.presses = 4;
      Future<void> leave() async {
        await tester.lifecycle(AppLifecycleState.inactive);
        await tester.lifecycle(AppLifecycleState.resumed);
      }

      await leave();
      final store = await launchAsOwner(tester);
      expect(tester.game.sim.presses, 4);

      // Lost in the middle of a round, it lasts up to the shelf.
      store.pro = false;
      await tester.pump();
      expect(find.byType(PlayScreen), findsOneWidget);
      await leave();
      await tester.launch();
      expect(find.byType(PlayScreen), findsNothing);
      expect(find.byType(LabScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('numbers that no button leads to give the tank of free play', (
      tester,
    ) async {
      for (final saved in [
        '{"water":"syrup","pieces":6,"targets":3}',
        '{"water":"thin","pieces":6,"targets":9}',
        '{"water":"thin","pieces":-6,"targets":3}',
      ]) {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.withData({
              'progress': seen,
              'settings': '{"v":1,"lab":{"rings":$saved}}',
            });
        await launchAsOwner(tester);
        await tester.tapAndWait(button(Toy.rings));
        await tester.tapAndWait(play);
        expect(tank(tester), (normalDrag, 10, 2), reason: saved);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('every button is big enough, and says what it changes', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }

      await launchAsOwner(tester);
      await check();
      await tester.tapAndWait(button(Toy.rings));
      await check();
      expect(
        tester.getSemantics(find.text('10')),
        isSemantics(label: '${l10n.labRings}: 10', isLiveRegion: true),
      );
      for (final (label, on) in [
        (l10n.labFewer(l10n.labRings), true),
        (l10n.labMore(l10n.labRings), false),
      ]) {
        expect(
          tester.getSemantics(find.byTooltip(label)),
          isSemantics(
            tooltip: label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: on,
          ),
        );
      }

      await tester.tapAndWait(play);
      await check();
      expect(find.bySemanticsLabel(l10n.tankLab), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });
  });

  group('past tanks:', () {
    late DateTime now;
    DateTime clock() => now;
    setUp(() => now = DateTime(2027, 2, 10, 20));

    final wayIn = find.byTooltip(l10n.archive);
    Finder toyButton(Toy toy) =>
        find.widgetWithText(FilledButton, toyName(l10n, toy));
    String json(TankConfig tank) => jsonEncode(tank.toJson());

    /// On a small phone the last two buttons are below the screen.
    Future<void> tapToy(WidgetTester tester, Toy toy) async {
      await tester.ensureVisible(toyButton(toy));
      await tester.pump();
      await tester.tapAndWait(toyButton(toy));
    }

    Future<Store> launchAsOwner(
      WidgetTester tester, {
      FakeAnalytics? statistics,
      FakeAds? sdk,
      FakeOutput? output,
      ShareImage? share,
    }) async {
      final store = await tester.launch(
        billing: FakeBilling()..owned = Ownership.owned,
        statistics: statistics,
        sdk: sdk,
        output: output,
        share: share,
        clock: clock,
      );
      await tester.pump();
      expect(store.pro, isTrue);
      return store;
    }

    Future<void> leave(WidgetTester tester) async {
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);
    }

    testWidgets('a day gone by is picked and played on its own tank', (
      tester,
    ) async {
      await launchAsOwner(tester);
      await tester.tapAndWait(wayIn);
      // Yesterday is picked from the start.
      expect(find.text('Tuesday, February 9, 2027'), findsOneWidget);
      await tester.tapAndWait(find.text('3'));
      expect(find.text('Wednesday, February 3, 2027'), findsOneWidget);
      for (final toy in Toy.values) {
        await tapToy(tester, toy);
        expect(json(tester.game.config), json(dailyTank(toy, 20270203).tank));
        expect(
          json(tester.game.config),
          isNot(json(dailyTank(toy, 20270210).tank)),
        );
        // Starting over stays on that day.
        await tester.tapAndWait(find.byTooltip(l10n.startOver));
        expect(json(tester.game.config), json(dailyTank(toy, 20270203).tank));
        // Back leads to the calendar, with the day still picked.
        await tester.tapAndWait(find.byTooltip(l10n.backToArchive));
        expect(find.text('Wednesday, February 3, 2027'), findsOneWidget);
      }
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
    });

    testWidgets('without Pro the calendar can be seen, and playing leads to '
        'the Pro page', (tester) async {
      final statistics = FakeAnalytics();
      final store = await tester.launch(clock: clock, statistics: statistics);
      await tester.tapAndWait(wayIn);
      await tester.tapAndWait(find.text('3'));
      for (final toy in Toy.values) {
        expect(
          find.descendant(of: toyButton(toy), matching: find.text(l10n.pro)),
          findsOneWidget,
        );
        await tapToy(tester, toy);
        expect(find.byType(PlayScreen), findsNothing);
        expect(find.byType(ProScreen), findsOneWidget);
        expect(find.text(l10n.proArchive), findsOneWidget);
        await tester.tapAndWait(find.byTooltip(back));
        expect(find.byType(ArchiveScreen), findsOneWidget);
      }
      expect(statistics.lines, [
        for (final _ in Toy.values) 'pro_view {source: archive}',
      ]);

      // Bought there, the same button plays the day that was picked.
      await tapToy(tester, Toy.hoops);
      await tester.tapAndWait(find.text(l10n.proBuy(r'$3.99')));
      expect(store.pro, isTrue);
      await tester.tapAndWait(find.byTooltip(back));
      expect(find.text(l10n.pro), findsNothing);
      await tester.tapAndWait(toyButton(Toy.hoops));
      expect(
        json(tester.game.config),
        json(dailyTank(Toy.hoops, 20270203).tank),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a small phone shows two toys and a part of the third, a '
        'taller one shows all four', (tester) async {
      // The last month with six rows of weeks.
      now = DateTime(2027, 5, 31);
      List<bool> inView() => [
        for (final toy in Toy.values)
          toyButton(toy).hitTestable().evaluate().isNotEmpty,
      ];
      await tester.launch(clock: clock);
      await tester.tapAndWait(wayIn);
      expect(inView().take(2), [true, true]);
      expect(tester.getRect(toyButton(Toy.fishing)).top, lessThan(640));

      await tester.launch(clock: clock, size: const Size(360, 800));
      await tester.tapAndWait(wayIn);
      expect(inView(), [true, true, true, true]);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('only the days from 2027 to yesterday can be picked', (
      tester,
    ) async {
      await launchAsOwner(tester);
      await tester.tapAndWait(wayIn);
      for (final day in ['10', '11']) {
        await tester.tapAndWait(find.text(day));
        expect(find.text('Tuesday, February 9, 2027'), findsOneWidget);
      }
      await tester.tapAndWait(find.byTooltip('Previous month'));
      await tester.tapAndWait(find.text('1'));
      expect(find.text('Friday, January 1, 2027'), findsOneWidget);
      expect(find.byTooltip('Previous month'), findsNothing);
    });

    testWidgets('a clock from before 2027 still has yesterday', (tester) async {
      now = DateTime(2026, 12, 30, 9);
      await launchAsOwner(tester);
      await tester.tapAndWait(wayIn);
      expect(find.text('Tuesday, December 29, 2026'), findsOneWidget);
      await tester.tapAndWait(toyButton(Toy.rings));
      expect(
        json(tester.game.config),
        json(dailyTank(Toy.rings, 20261229).tank),
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a finished round counts and earns stars, but mends no streak, '
        'sets no record and shows no ad', (tester) async {
      // Only the 9th is missing between two streaks.
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'progress': '{"v":1,"tutorialSeen":true,"sessions":4}',
            'daily': jsonEncode({
              'v': 1,
              'done': {
                'rings': [20270207, 20270208, 20270210],
              },
            }),
          });
      final statistics = FakeAnalytics();
      final sdk = FakeAds();
      final store = await tester.launch(
        statistics: statistics,
        sdk: sdk,
        clock: clock,
      );
      // An ad is there from before Pro.
      now = now.add(const Duration(minutes: 4));
      store.pro = true;
      await tester.pump();
      expect(find.text(l10n.streak(1)), findsOneWidget);
      await tester.tapAndWait(wayIn);
      await tester.tapAndWait(toyButton(Toy.rings));
      store.pro = false;
      tester.game.onPress!();
      tester.game.sim
        ..time = 42.3
        ..presses = 31;
      tester.game.done.value = true;
      await tester.play(1);

      expect(find.text(l10n.resultStats(42.3, 31)), findsOneWidget);
      expect(find.text(l10n.resultBestSeconds(42.3)), findsNothing);
      expect(find.text(l10n.resultBestPresses(31)), findsNothing);
      expect(find.textContaining('streak'), findsNothing);
      expect(store.records.bestSeconds, isEmpty);
      expect(store.records.bestPresses, isEmpty);
      expect(store.progress.roundsDone, 1);
      expect(store.daily.done, {
        'rings': {20270207, 20270208, 20270210},
      });
      expect(store.daily.stars, {'rings.20270209': 3});
      expect(statistics.lines, [
        'round_start {toy: rings, mode: archive}',
        'round_done {toy: rings, mode: archive, seconds: 42.3, pumps: 31, stars: 3}',
      ]);

      await tester.tapAndWait(find.text(l10n.backToArchive));
      expect(find.byType(ArchiveScreen), findsOneWidget);
      expect(sdk.shown, isEmpty);
      expect(store.rounds.unfinished, isEmpty);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text(l10n.streak(1)), findsOneWidget);
    });

    testWidgets('each day shows its stars, those of all toys in the calendar '
        'and those of each toy on its button', (tester) async {
      final semantics = tester.ensureSemantics();
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'progress': seen,
            'daily': jsonEncode({
              'v': 1,
              'done': {
                'rings': [20270203, 20270210],
                'hoops': [20270203],
              },
              'stars': {
                'rings.20270203': 3,
                'hoops.20270203': 2,
                'rings.20270209': 1,
                'rings.20270210': 2,
              },
            }),
          });
      final store = await launchAsOwner(tester);
      await tester.tapAndWait(wayIn);
      Finder inCell(int day, String text) => find.descendant(
        of: find.byKey(ValueKey(DateTime(2027, 2, day))),
        matching: find.text(text),
      );
      int starsOn(Toy toy) => tester
          .widget<Stars>(
            find.descendant(of: toyButton(toy), matching: find.byType(Stars)),
          )
          .count;
      expect(inCell(3, '★5'), findsOneWidget);
      expect(inCell(9, '★1'), findsOneWidget);
      // Today can be seen too, before it can be picked.
      expect(inCell(10, '★2'), findsOneWidget);
      expect(find.textContaining('★'), findsNWidgets(3));
      expect((starsOn(Toy.rings), starsOn(Toy.hoops)), (1, 0));
      await tester.tapAndWait(find.text('3'));
      expect((starsOn(Toy.rings), starsOn(Toy.hoops)), (3, 2));
      expect(
        find.bySemanticsLabel(RegExp('^3, .*2027\n${l10n.starsOf(5, 12)}\$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('${l10n.toyHoops}\n${l10n.starsOf(2, 3)}'),
        findsOneWidget,
      );

      // Fewer stars take none away; more are there on the way back.
      final goal = dailyTank(Toy.hoops, 20270203).goal;
      for (final (presses, stars, both) in [(999, 2, '★5'), (goal, 3, '★6')]) {
        await tester.tapAndWait(toyButton(Toy.hoops));
        tester.game.sim.presses = presses;
        tester.game.done.value = true;
        await tester.play(1);
        await tester.tapAndWait(find.text(l10n.backToArchive));
        expect(starsOn(Toy.hoops), stars);
        expect(inCell(3, both), findsOneWidget);
      }
      expect(store.daily.starsOf('hoops', 20270203), 3);
      semantics.dispose();
    });

    testWidgets('each toy keeps its last unfinished round, apart from that of '
        'today', (tester) async {
      final store = await launchAsOwner(tester);
      await tester.tapAndWait(find.text(l10n.today).first);
      tester.game.sim.presses = 2;
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

      await tester.tapAndWait(wayIn);
      for (final (toy, presses) in [(Toy.rings, 4), (Toy.hoops, 5)]) {
        await tester.tapAndWait(toyButton(toy));
        expect(tester.game.sim.presses, 0);
        tester.game.sim.presses = presses;
        await tester.tapAndWait(find.byTooltip(l10n.backToArchive));
      }
      expect(store.rounds.unfinished.keys, [
        'rings.daily',
        'rings.archive',
        'hoops.archive',
      ]);
      for (final (toy, presses) in [(Toy.rings, 4), (Toy.hoops, 5)]) {
        await tester.tapAndWait(toyButton(toy));
        expect(tester.game.sim.presses, presses);
        await tester.tapAndWait(find.byTooltip(l10n.backToArchive));
      }

      // Another day starts its own round.
      await tester.tapAndWait(find.text('3'));
      await tester.tapAndWait(toyButton(Toy.rings));
      expect(tester.game.sim.presses, 0);
      await tester.tapAndWait(find.byTooltip(l10n.backToArchive));

      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      await tester.tapAndWait(find.text(l10n.today).first);
      expect(tester.game.sim.presses, 2);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('closed in its round, the app opens on it, also on a later '
        'day, but not once Pro is gone', (tester) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await launchAsOwner(tester);
      await tester.tapAndWait(wayIn);
      await tester.tapAndWait(find.text('3'));
      await tester.tapAndWait(toyButton(Toy.hoops));
      tester.game.sim.presses = 4;
      await leave(tester);

      now = DateTime(2027, 2, 12, 9);
      await launchAsOwner(tester);
      expect(
        json(tester.game.config),
        json(dailyTank(Toy.hoops, 20270203).tank),
      );
      expect(tester.game.sim.presses, 4);
      await leave(tester);

      await tester.launch(clock: clock);
      expect(find.byType(PlayScreen), findsNothing);
      expect(find.byType(ArchiveScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);

      // The page is below the round that the app opened on, and has its day,
      // also when it is opened again: another day would replace the round.
      await launchAsOwner(tester);
      await tester.tapAndWait(find.byTooltip(l10n.backToArchive));
      expect(find.text('Wednesday, February 3, 2027'), findsOneWidget);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      await tester.tapAndWait(wayIn);
      expect(find.text('Wednesday, February 3, 2027'), findsOneWidget);
      await tester.tapAndWait(toyButton(Toy.hoops));
      expect(tester.game.sim.presses, 4);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the button of a toy says when a day would replace its '
        'unfinished round', (tester) async {
      final store = await launchAsOwner(tester);
      final note = find.text(l10n.archiveReplaces('Feb 9, 2027'));
      Finder noteOf(Toy toy) =>
          find.descendant(of: toyButton(toy), matching: note);
      await tester.tapAndWait(wayIn);
      await tester.tapAndWait(toyButton(Toy.rings));
      await tester.tapAndWait(find.byTooltip(l10n.backToArchive));
      // Nothing is lost with a round that was never pumped.
      await tester.tapAndWait(find.text('3'));
      expect(note, findsNothing);

      await tester.tapAndWait(find.text('9'));
      await tester.tapAndWait(toyButton(Toy.rings));
      tester.game.sim.presses = 4;
      await tester.tapAndWait(find.byTooltip(l10n.backToArchive));
      expect(note, findsNothing);
      await tester.tapAndWait(find.text('3'));
      expect(noteOf(Toy.rings), findsOneWidget);
      expect(noteOf(Toy.hoops), findsNothing);
      // Above the name: a screen that cuts the button off never hides the note
      // alone.
      expect(
        tester.getBottomLeft(note).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.text(l10n.toyRings)).dy),
      );

      // Without Pro the button leads to the Pro page and replaces nothing.
      store.pro = false;
      await tester.pump();
      expect(note, findsNothing);
      store.pro = true;
      await tester.pump();

      await tester.tapAndWait(toyButton(Toy.rings));
      expect(tester.game.sim.presses, 0);
      await tester.tapAndWait(find.byTooltip(l10n.backToArchive));
      expect(note, findsNothing);
    });

    testWidgets('a stored day that is not in the calendar gives yesterday', (
      tester,
    ) async {
      for (final day in ['20270210', '20261231', '99999999', '"x"']) {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.withData({
              'progress': seen,
              'rounds':
                  '{"v":1,"playing":null,'
                  '"unfinished":{"rings.archive":{"day":$day}}}',
            });
        await launchAsOwner(tester);
        await tester.tapAndWait(wayIn);
        expect(
          find.text('Tuesday, February 9, 2027'),
          findsOneWidget,
          reason: day,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('picking a day is felt only through the settings of the app', (
      tester,
    ) async {
      final platform = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          platform.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await launchAsOwner(tester);
      await tester.tapAndWait(wayIn);
      await tester.tapAndWait(find.text('3'));
      await tester.tapAndWait(find.text('February 2027'));
      expect(platform, isNot(contains('HapticFeedback.vibrate')));
    });

    testWidgets('a result can be shared', (tester) async {
      var shared = 0;
      await launchAsOwner(tester, share: (_, _) async => shared++);
      await tester.tapAndWait(wayIn);
      await tester.tapAndWait(toyButton(Toy.rings));
      tester.game.done.value = true;
      await tester.play(1);
      await tester.runAsync(() async {
        await tester.tap(find.byTooltip(l10n.shareResult));
        while (shared == 0) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      expect(shared, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('every button is big enough and has a name to read out', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      }

      await tester.launch(clock: clock);
      await check();
      await tester.tapAndWait(wayIn);
      await check();

      await launchAsOwner(tester);
      await tester.tapAndWait(wayIn);
      await tester.tapAndWait(toyButton(Toy.rings));
      await check();
      expect(
        find.bySemanticsLabel('Tuesday, February 9, 2027'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
      semantics.dispose();
    });
  });

  group('sharing a result:', () {
    final button = find.byTooltip(l10n.shareResult);
    late List<(Uint8List, Rect)> shared;
    Future<void> share(Uint8List png, Rect origin) async =>
        shared.add((png, origin));
    setUp(() => shared = []);

    /// The picture is made outside the clock of the test.
    Future<void> waitFor(WidgetTester tester, bool Function() done) async {
      for (var i = 0; !done(); i++) {
        expect(i, lessThan(200), reason: 'waiting for the picture');
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
    }

    Future<void> finish(WidgetTester tester) async {
      tester.game.done.value = true;
      await tester.play(1);
      expect(find.byType(ResultCard), findsOneWidget);
    }

    for (final (mode, open) in [
      (
        'free',
        (WidgetTester t) => t.tapAndWait(find.byIcon(Icons.trip_origin)),
      ),
      ('daily', (WidgetTester t) => t.tapAndWait(find.text(l10n.today).first)),
      (
        'challenge',
        (WidgetTester t) async {
          await t.tapAndWait(find.text(l10n.challenges));
          await t.tapAndWait(find.text('1').first);
        },
      ),
    ]) {
      testWidgets('a picture of the toy in its skin goes to the phone from '
          '$mode', (tester) async {
        final statistics = FakeAnalytics();
        final store = await tester.launch(share: share, statistics: statistics);
        store.settings = store.settings.copyWith(
          skins: {Toy.rings.name: Skin.bubblegum.name},
        );
        await open(tester);
        expect(button, findsNothing);
        await finish(tester);
        final place = tester.getRect(
          find.widgetWithIcon(IconButton, Icons.share),
        );
        await tester.tap(button);
        await waitFor(tester, () => shared.isNotEmpty);

        final (png, origin) = shared.single;
        expect(origin, place);
        expect(statistics.lines.last, 'share {toy: rings, mode: $mode}');
        final (size, corner, middle, underlined) = (await tester.runAsync(
          () async {
            final image = await decodeImageFromList(png);
            final bytes = (await image.toByteData())!;
            Color at(int x, int y) {
              final i = (y * image.width + x) * 4;
              return Color.fromARGB(
                bytes.getUint8(i + 3),
                bytes.getUint8(i),
                bytes.getUint8(i + 1),
                bytes.getUint8(i + 2),
              );
            }

            // How Flutter marks text that has no style of the app.
            const marked = Color(0xFFFFFF00);
            return (
              (image.width, image.height),
              at(5, 5),
              at(540, 800),
              [
                for (var y = 0; y < image.height; y += 2)
                  if (at(540, y) == marked) y,
              ],
            );
          },
        ))!;
        expect(size, (1080, 1920));
        expect(corner, Skin.bubblegum.caseColor);
        expect(middle, isNot(Skin.bubblegum.caseColor), reason: 'the tank');
        expect(underlined, isEmpty);
        expect(find.byType(ResultCard), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('the picture has none of the bubbles of the last piece', (
      tester,
    ) async {
      await tester.launch(share: share);
      await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
      final game = tester.game, sim = game.sim;
      // The same for both pictures.
      await waitFor(
        tester,
        () => ![game.art, game.backdrop, game.floorPicture].contains(null),
      );
      for (final piece in sim.pieces.skip(1)) {
        piece.scored = piece.landed = true;
      }
      await tester.play(5);
      sim.pieces.first.body.setTransform(
        Vector2(hoops[0].x, hoops[0].y - 1.3),
        const Rot.identity(),
      );
      while (find.byType(ResultCard).evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 33));
      }
      expect(game.bubbleCount, greaterThan(50));
      await tester.tap(button);
      await waitFor(tester, () => shared.length == 1);
      await tester.play(8);
      expect(game.bubbleCount, 0);
      await tester.tap(button);
      await waitFor(tester, () => shared.length == 2);
      // Not `expect(a, b)`: a mismatch would print the whole picture.
      expect(listEquals(shared[0].$1, shared[1].$1), isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the picture has the backdrop of the toy', (tester) async {
      final store = await tester.launch(share: share);
      store
        ..progress = store.progress.copyWith(
          stars: {for (final challenge in challenges) challenge.id: 1},
        )
        ..settings = store.settings.copyWith(backdrops: {'rings': 'pond'});
      await tester.loadPicture(Backdrop.pond.asset);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      await finish(tester);
      await tester.tap(button);
      await waitFor(tester, () => shared.isNotEmpty);
      final (red, green, blue) = (await tester.runAsync(() async {
        final image = await decodeImageFromList(shared.single.$1);
        final bytes = (await image.toByteData())!;
        final i = (800 * image.width + 540) * 4;
        return (
          bytes.getUint8(i),
          bytes.getUint8(i + 1),
          bytes.getUint8(i + 2),
        );
      }))!;
      expect(green, greaterThan(red));
      expect(green, greaterThan(blue), reason: 'plain water is blue');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the print of the decor goes from side to side behind the toy, '
        'and not behind the text', (tester) async {
      final store = await tester.launch(share: share);
      store
        ..progress = store.progress.copyWith(roundsDone: 25)
        ..settings = store.settings.copyWith(decors: {'rings': 'dots'});
      await tester.pump();
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      await finish(tester);
      await tester.tap(button);
      await waitFor(tester, () => shared.isNotEmpty);
      final printed = (await tester.runAsync(() async {
        final image = await decodeImageFromList(shared.single.$1);
        final bytes = (await image.toByteData())!;
        final plain = Skin.sunny.caseColor.toARGB32() << 8 & 0xFFFFFFFF | 0xFF;
        // The rows with something on them in the outermost 20 of 360 dp.
        return [
          for (final from in [0, image.width - 60])
            {
              for (var y = 0; y < image.height; y++)
                for (var x = from; x < from + 60; x++)
                  if (bytes.getUint32((y * image.width + x) * 4) != plain) y,
            },
        ];
      }))!;
      for (final rows in printed) {
        expect(rows, isNotEmpty);
        // Below the lines at the top and above the address at the bottom.
        expect(rows.reduce(math.min), greaterThan(3 * 110));
        expect(rows.reduce(math.max), lessThan(1920 - 3 * 34));
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a second tap waits for the first sheet', (tester) async {
      final sheet = Completer<void>();
      await tester.launch(
        share: (png, origin) {
          shared.add((png, origin));
          return sheet.future;
        },
      );
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      await finish(tester);
      await tester.tap(button);
      await tester.tap(button);
      await waitFor(tester, () => shared.isNotEmpty);
      await tester.tap(button);
      await tester.play(0.5);
      expect(shared, hasLength(1));

      sheet.complete();
      await tester.pump();
      await tester.tap(button);
      await waitFor(tester, () => shared.length == 2);
      expect(find.text(l10n.shareFailed), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a phone that cannot share says so, and can be asked again', (
      tester,
    ) async {
      var asked = 0;
      await tester.launch(
        share: (_, _) async {
          asked++;
          throw StateError('no share sheet');
        },
      );
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      await finish(tester);
      await tester.tap(button);
      await waitFor(tester, () => asked == 1);
      await tester.pump();
      expect(find.text(l10n.shareFailed), findsOneWidget);
      await tester.tap(button);
      await waitFor(tester, () => asked == 2);
      await tester.play(1);
      await tester.pumpWidget(const SizedBox());
    });

    for (final (way, out) in [
      ('left', l10n.toShelf),
      ('playing again', l10n.playAgain),
    ]) {
      testWidgets('$way before the picture is ready, nothing is shared', (
        tester,
      ) async {
        await tester.launch(share: share);
        await tester.tapAndWait(find.byIcon(Icons.trip_origin));
        await finish(tester);
        await tester.tap(button);
        await tester.tap(find.text(out));
        // On the way to the shelf the screen is still there by then.
        for (var i = 0; i < 10; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await tester.pump(const Duration(milliseconds: 1));
        }
        expect(find.byType(PlayScreen), findsOneWidget);
        await tester.play(1);
        expect(shared, isEmpty);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('the tutorial has no picture', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await tester.launch(share: share);
      await tester.landRing();
      expect(find.text(l10n.tutorialDone), findsOneWidget);
      expect(button, findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the tutorial', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    testWidgets('opens the first time only, once it is skipped', (
      tester,
    ) async {
      var store = await tester.launch();
      expect(find.text(l10n.tutorialHold), findsOneWidget);
      expect(tester.game.config.toy, Toy.rings);
      expect(tester.game.sim.pieces, hasLength(3));

      await tester.tapAndWait(find.text(l10n.tutorialSkip));
      expect(find.byType(TutorialScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      expect(store.progress.tutorialSeen, isTrue);

      store = await tester.launch();
      expect(find.byType(TutorialScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    for (final hint in TutorialHint.values) {
      testWidgets('can be skipped at the hint "${hint.name}"', (tester) async {
        final rounds = Session.rounds;
        final store = await tester.launch();
        await tester.followTo(hint);
        expect(Session.recording, isFalse);
        await tester.tapAndWait(find.text(l10n.tutorialSkip));
        expect(find.text(l10n.shelfSubtitle), findsOneWidget);
        expect(store.progress.tutorialSeen, isTrue);
        expect(store.progress.roundsDone, 0);
        expect(store.records.bestSeconds, isEmpty);
        expect(store.rounds.unfinished, isEmpty);
        expect(Session.rounds, rounds);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('ends with the first ring on a peg and is not a round', (
      tester,
    ) async {
      final rounds = Session.rounds;
      final output = FakeOutput();
      final store = await tester.launch(output: output);
      await tester.landRing();
      expect(find.text(l10n.tutorialDone), findsOneWidget);
      expect(find.text(l10n.tutorialHold), findsNothing);
      expect(find.text(l10n.tutorialSkip), findsNothing);
      expect(output.sounds, [app.Sound.score]);
      expect(store.progress.tutorialSeen, isTrue);

      await tester.tapAndWait(find.text(l10n.tutorialPlay));
      expect(find.byType(TutorialScreen), findsNothing);
      expect(find.text('0 / 10'), findsOneWidget);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      expect(store.progress.roundsDone, 0);
      expect(store.records.bestSeconds, isEmpty);
      expect(store.records.bestPresses, isEmpty);
      expect(Session.rounds, rounds);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('skipped while a ring falls down a peg, it does not end', (
      tester,
    ) async {
      final output = FakeOutput();
      await tester.launch(output: output);
      final ring = tester.game.sim.pieces.first..scored = true;
      ring.body.setTransform(
        Vector2(pegs[0].x, pegs[0].base + 0.3),
        const Rot.identity(),
      );
      await tester.tap(find.text(l10n.tutorialSkip));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 33));
        expect(find.text(l10n.tutorialDone), findsNothing);
      }
      expect(output.sounds, isEmpty);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('leaves the pumps of the round after it alone', (tester) async {
      final output = FakeOutput();
      await tester.launch(output: output);
      await tester.landRing();
      await tester.tap(find.text(l10n.tutorialPlay));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 33));

      // Pressed while the round still slides in over the tutorial.
      expect(find.byType(TutorialScreen), findsOneWidget);
      final round = tester
          .widget<GameWidget<TankGame>>(
            find.descendant(
              of: find.byType(PlayScreen),
              matching: find.byType(GameWidget<TankGame>),
            ),
          )
          .game!;
      round.pointerDown(1, tester.getBottomLeft(find.byType(PlayScreen)));
      output.stops = 0;
      await tester.play(0.2);
      expect(find.byType(TutorialScreen), findsOneWidget);
      expect(round.sim.push, greaterThan(0));
      expect(output.stops, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('opens again from the settings and keeps the open round', (
      tester,
    ) async {
      final sim = TankSim(freeRings)..presses = 7;
      final round = sim.save();
      sim.dispose();
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'progress': seen,
            'rounds': jsonEncode({
              'v': 1,
              'unfinished': {'rings.free': round},
            }),
          });
      final store = await tester.launch();
      Future<void> replay() async {
        await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
        await tester.tapAndWait(find.text(l10n.settingTutorial));
        expect(find.byType(TutorialScreen), findsOneWidget);
      }

      // Skipped, it leads back to the settings.
      await replay();
      await tester.tapAndWait(find.text(l10n.tutorialSkip));
      expect(find.text(l10n.settingTutorial), findsOneWidget);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

      await replay();
      await tester.landRing();
      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      expect(store.rounds.unfinished['rings.free'], round);

      await replay();
      await tester.landRing();
      await tester.tapAndWait(find.text(l10n.tutorialPlay));
      expect(tester.game.sim.pieces, hasLength(10));
      expect(tester.game.sim.presses, 7);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      expect(store.progress.roundsDone, 0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('closed in the middle, it starts again at the next launch', (
      tester,
    ) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      var store = await tester.launch();
      await tester.followTo(TutorialHint.release);
      expect(tester.game.sim.pumps[0].held, isTrue);
      await tester.lifecycle(AppLifecycleState.inactive);
      expect(tester.game.sim.pumps[0].held, isFalse);
      expect(store.rounds.unfinished, isEmpty);

      // Back in the app without a restart, it goes on where it was.
      await tester.lifecycle(AppLifecycleState.resumed);
      await tester.play(1.4);
      expect(find.text(l10n.tutorialReleaseDone), findsOneWidget);

      store = await tester.launch();
      expect(store.progress.tutorialSeen, isFalse);
      expect(find.text(l10n.tutorialHold), findsOneWidget);

      // The system's Back skips it.
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      expect(store.progress.tutorialSeen, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('gives way to the round the app was closed in', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'rounds': jsonEncode({
              'v': 1,
              'playing': 'hoops.free',
              'unfinished': {'hoops.free': hoopsRound()},
            }),
          });
      await tester.launch();
      expect(find.byType(PlayScreen), findsOneWidget);
      expect(find.byType(TutorialScreen), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    for (final (name, system, reduced) in [
      ('pop', FakeAccessibilityFeatures(), false),
      (
        'do not pop with reduced motion on Android',
        FakeAccessibilityFeatures(disableAnimations: true),
        true,
      ),
      (
        'do not pop with reduced motion on iOS',
        FakeAccessibilityFeatures(reduceMotion: true),
        true,
      ),
    ]) {
      testWidgets('its hints $name', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue = system;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.launch();
        final hint = find.text(l10n.tutorialHold);
        await tester.pump(const Duration(milliseconds: 40));
        final early = tester.getRect(hint).width;
        await tester.pump(const Duration(seconds: 1));
        final late = tester.getRect(hint).width;
        expect(early, reduced ? late : lessThan(late));
        await tester.pumpWidget(const SizedBox());
      });
    }
  });

  group('backdrops:', () {
    // The test font is wide, and the two tabs need more room with it.
    const size = Size(400, 720);

    Backdrop shown(WidgetTester tester, Toy toy) => tester
        .widgetList<ToyCase>(find.byType(ToyCase))
        .elementAt(toy.index)
        .backdrop;

    Future<void> openTab(WidgetTester tester, String toy) async {
      await tester.tapAndWait(find.byTooltip(l10n.changeLook(toy)));
      await tester.tapAndWait(find.text(l10n.tabBackdrops));
    }

    testWidgets('a tank has the picture of its toy while it is open', (
      tester,
    ) async {
      await tester.launch(size: size);
      await tester.loadPicture(ringsArt);
      await tester.loadPicture(hoopsArt);
      await tester.loadPicture(fishingArt);
      await tester.loadPicture(coinArt);
      await tester.loadPicture(floorArt);
      for (final (toy, size) in [
        (Toy.rings, ringsArtSize),
        (Toy.hoops, hoopsArtSize),
        (Toy.fishing, fishingArtSize),
        (Toy.coins, coinArtSize),
      ]) {
        final toyCase = find.byType(ToyCase).at(toy.index);
        await tester.ensureVisible(toyCase);
        await tester.tapAndWait(toyCase);
        final game = tester.game;
        expect(game.config.toy, toy);
        expect(game.art?.width, size.width);
        expect(game.floorPicture?.width, floorArtSize.width);
        await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
        expect(game.art, isNull);
        expect(game.floorPicture, isNull);
      }
    });

    testWidgets('one picked is on the shelf at once and in the tank, and is '
        'kept', (tester) async {
      var store = await tester.launch(size: size);
      store.progress = store.progress.copyWith(roundsDone: 3);
      await openTab(tester, l10n.toyRings);
      await tester.tapAndWait(find.text(l10n.backdropReef));
      expect(shown(tester, Toy.rings), Backdrop.reef);
      expect(shown(tester, Toy.hoops), Backdrop.water);

      store = await tester.launch(size: size);
      expect(store.settings.backdrops, {'rings': 'reef'});
      expect(shown(tester, Toy.rings), Backdrop.reef);
      await tester.loadPicture(Backdrop.reef.asset);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      final game = tester.game;
      expect(game.backdrop, isNotNull);

      // The view lets go of the picture when it closes.
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(game.backdrop, isNull);

      Backdrop inTank() =>
          tester.widget<TankView>(find.byType(TankView)).backdrop;
      await tester.loadPicture(Backdrop.water.asset);
      await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
      expect(inTank(), Backdrop.water);
      expect(tester.game.backdrop, isNotNull);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

      // The tutorial is played on the rings.
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      await tester.tapAndWait(find.text(l10n.settingTutorial));
      expect(tester.game, isA<TutorialGame>());
      expect(inTank(), Backdrop.reef);
      expect(tester.game.backdrop, isNotNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('locked ones say what is missing and are not put on', (
      tester,
    ) async {
      final output = FakeOutput();
      final store = await tester.launch(
        output: output,
        size: size,
        clock: () => DateTime(2027, 1, 10, 12),
      );
      store
        ..progress = store.progress.copyWith(
          roundsDone: 1,
          stars: {'rings.1': 3},
        )
        ..daily = store.daily.finish('rings', 20270109);
      await openTab(tester, l10n.toyRings);
      expect(find.text(l10n.roundsLeft(2)), findsOneWidget);
      expect(find.text(l10n.starsLeft(13)), findsOneWidget);
      expect(find.text(l10n.daysLeft(4)), findsOneWidget);
      expect(find.text(l10n.daysLeft(19)), findsOneWidget);
      expect(find.text(l10n.roundsLeft(99)), findsOneWidget);
      expect(
        find.byIcon(Icons.lock),
        findsNWidgets(Backdrop.values.length - 1),
      );
      final semantics = tester.ensureSemantics();
      await tester.pump();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(
        find.bySemanticsLabel(
          '${l10n.skinLocked}\n${l10n.backdropSunset}\n${l10n.daysLeft(4)}',
        ),
        findsOneWidget,
      );
      semantics.dispose();
      for (final name in [
        l10n.backdropReef,
        l10n.backdropPond,
        l10n.backdropSunset,
        l10n.backdropJellyfish,
        l10n.backdropCastle,
      ]) {
        output.beats.clear();
        await tester.ensureVisible(find.text(name));
        await tester.tapAndWait(find.text(name));
        expect(output.beats, [
          [(20, 90), (20, 90)],
        ]);
      }
      expect(shown(tester, Toy.rings), Backdrop.water);
      expect(store.settings.backdrops, isEmpty);
    });

    testWidgets('the round that opens one says so, and only that one', (
      tester,
    ) async {
      final store = await tester.launch(size: size);
      store.progress = store.progress.copyWith(roundsDone: 1);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      for (final (round, says) in [
        (2, findsNothing),
        (3, findsOneWidget),
        (4, findsNothing),
      ]) {
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        expect(
          find.text(l10n.backdropOpened(l10n.backdropReef)),
          says,
          reason: 'round $round',
        );
        await tester.tapAndWait(find.text(l10n.playAgain));
      }
      // It is not put on by itself.
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(shown(tester, Toy.rings), Backdrop.water);
    });

    testWidgets('the fifth day in a row opens the sunset', (tester) async {
      final store = await tester.launch(clock: () => DateTime(2027, 1, 10, 12));
      store.progress = store.progress.copyWith(roundsDone: 5);
      for (var day = 20270106; day < 20270110; day++) {
        store.daily = store.daily.finish('hoops', day);
      }
      await tester.pump();
      await tester.tapAndWait(find.text(l10n.today).first);
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      expect(
        find.text(l10n.backdropOpened(l10n.backdropSunset)),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the album:', () {
    DateTime clock() => DateTime(2027, 1, 10, 12);
    final card = find.text(l10n.album);

    void saved(
      Map<String, List<int>> done, {
      Map<String, int> stars = const {},
    }) => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'progress': seen,
          'daily': jsonEncode({'v': 1, 'done': done, 'stars': stars}),
        });

    testWidgets('a card on the shelf counts the stickers and opens it', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      // The stars of a past tank are no sticker.
      saved(
        {
          'rings': [20270107, 20270108],
          'hoops': [20270108],
        },
        stars: {'rings.20270101': 3},
      );
      await tester.launch(clock: clock);
      await tester.ensureVisible(card);
      expect(find.text('3 / 24'), findsOneWidget);
      expect(
        tester.getSemantics(card).label,
        '${l10n.album}\n${l10n.stickersOf(3, 24)}',
      );
      await tester.tapAndWait(card);
      expect(find.byType(AlbumScreen), findsOneWidget);
      expect(find.text(l10n.albumHow), findsOneWidget);
      for (final sticker in Sticker.values) {
        final open = sticker.index < 3;
        expect(
          find.text(l10n.stickerName(sticker.name)),
          open ? findsOneWidget : findsNothing,
        );
        expect(
          find.text(l10n.stickerLocked(sticker.index + 1)),
          open ? findsNothing : findsOneWidget,
        );
      }
      expect(find.byIcon(Icons.lock), findsNWidgets(21));
      expect(
        find.bySemanticsLabel('${l10n.skinLocked}\n${l10n.stickerLocked(4)}'),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.byType(AlbumScreen), findsNothing);
      semantics.dispose();
    });

    testWidgets('once it is full it asks for no more tanks', (tester) async {
      saved({
        'rings': [for (var day = 1; day <= 24; day++) 20261200 + day],
      });
      await tester.launch(clock: clock);
      await tester.ensureVisible(card);
      expect(find.text('24 / 24'), findsOneWidget);
      await tester.tapAndWait(card);
      expect(find.byIcon(Icons.lock), findsNothing);
      expect(find.text(l10n.albumHow), findsNothing);
    });

    testWidgets('the first round on the tank of today says its sticker, and '
        'the next one on it says none', (tester) async {
      saved({
        'hoops': [20270108],
      });
      await tester.launch(clock: clock);
      await tester.tapAndWait(find.text(l10n.today).first);
      final says = find.text(
        l10n.stickerOpened(l10n.stickerName(Sticker.starfish.name)),
      );
      for (final found in [findsOneWidget, findsNothing]) {
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        expect(find.byType(ResultCard), findsOneWidget);
        expect(says, found);
        await tester.tapAndWait(find.text(l10n.playAgain));
      }
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.text('2 / 24'), findsOneWidget);
    });
  });

  group('decors:', () {
    const size = Size(400, 720);

    Decor shown(WidgetTester tester, Toy toy) => tester
        .widgetList<ToyCase>(find.byType(ToyCase))
        .elementAt(toy.index)
        .decor;

    Future<void> openTab(WidgetTester tester, String toy) async {
      await tester.tapAndWait(find.byTooltip(l10n.changeLook(toy)));
      await tester.tapAndWait(find.text(l10n.tabDecors));
    }

    testWidgets('one picked is on the shelf at once and in the tank, and is '
        'kept', (tester) async {
      var store = await tester.launch(size: size);
      store
        ..progress = store.progress.copyWith(roundsDone: 25)
        ..settings = store.settings.copyWith(skins: {'rings': 'mint'});
      await openTab(tester, l10n.toyRings);
      // Each one is shown on the skin that the toy wears.
      List<(Skin, Decor)> cases() => [
        for (final SkinCase(:skin, :decor) in tester.widgetList<SkinCase>(
          find.byType(SkinCase),
        ))
          (skin, decor),
      ];
      expect(cases(), [for (final d in Decor.values) (Skin.mint, d)]);
      await tester.tapAndWait(find.text(l10n.decorDots));
      expect(shown(tester, Toy.rings), Decor.dots);
      expect(shown(tester, Toy.hoops), Decor.plain);
      // The skins stay plain, so that their colours can be compared.
      await tester.tapAndWait(find.text(l10n.tabSkins));
      expect(cases(), [for (final skin in Skin.values) (skin, Decor.plain)]);

      store = await tester.launch(size: size);
      expect(store.settings.decors, {'rings': 'dots'});
      expect(shown(tester, Toy.rings), Decor.dots);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      expect(tester.game.decor, Decor.dots);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
      expect(tester.game.decor, Decor.plain);
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

      // The tutorial is played on the rings.
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      await tester.tapAndWait(find.text(l10n.settingTutorial));
      expect(tester.game, isA<TutorialGame>());
      expect(tester.game.decor, Decor.dots);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('locked ones say what is missing and are not put on, with Pro '
        'too', (tester) async {
      final output = FakeOutput();
      final store = await tester.launch(
        output: output,
        size: size,
        clock: () => DateTime(2027, 1, 10, 12),
      );
      store
        ..pro = true
        ..progress = store.progress.copyWith(
          roundsDone: 5,
          stars: {'rings.1': 3},
        )
        ..daily = store.daily.finish('rings', 20270109);
      await openTab(tester, l10n.toyRings);
      expect(find.text(l10n.roundsLeft(20)), findsOneWidget);
      expect(find.text(l10n.starsLeft(29)), findsOneWidget);
      expect(find.text(l10n.daysLeft(9)), findsOneWidget);
      expect(find.text(l10n.roundsLeft(245)), findsOneWidget);
      expect(find.text(l10n.daysLeft(29)), findsOneWidget);
      expect(find.byIcon(Icons.lock), findsNWidgets(Decor.values.length - 1));
      final semantics = tester.ensureSemantics();
      await tester.pump();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(
        find.bySemanticsLabel(
          '${l10n.skinLocked}\n${l10n.decorCandy}\n${l10n.daysLeft(9)}',
        ),
        findsOneWidget,
      );
      semantics.dispose();
      for (final name in [
        l10n.decorDots,
        l10n.decorStars,
        l10n.decorCandy,
        l10n.decorWaves,
        l10n.decorCrown,
      ]) {
        output.beats.clear();
        await tester.ensureVisible(find.text(name));
        await tester.tapAndWait(find.text(name));
        expect(output.beats, [
          [(20, 90), (20, 90)],
        ]);
      }
      expect(shown(tester, Toy.rings), Decor.plain);
      expect(store.settings.decors, isEmpty);
    });

    testWidgets('the round that opens one says so, and only that one', (
      tester,
    ) async {
      final store = await tester.launch(size: size);
      store.progress = store.progress.copyWith(roundsDone: 23);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      for (final (round, says) in [
        (24, findsNothing),
        (25, findsOneWidget),
        (26, findsNothing),
      ]) {
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        expect(
          find.text(l10n.decorOpened(l10n.decorDots)),
          says,
          reason: 'round $round',
        );
        await tester.tapAndWait(find.text(l10n.playAgain));
      }
      // It is not put on by itself.
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(shown(tester, Toy.rings), Decor.plain);
    });
  });

  group('skins:', () {
    const locked = [(20, 90), (20, 90)];

    Skin worn(WidgetTester tester, Toy toy) => tester
        .widgetList<ToyCase>(find.byType(ToyCase))
        .elementAt(toy.index)
        .skin;

    Future<void> openSheet(WidgetTester tester, String toy) =>
        tester.tapAndWait(find.byTooltip(l10n.changeLook(toy)));

    // Not the ones on the toys behind it, which lead to Tank Lab.
    final proOnSheet = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(l10n.pro),
    );

    testWidgets('one picked is put on at once and kept', (tester) async {
      var store = await tester.launch();
      expect(worn(tester, Toy.rings), Skin.sunny);
      expect(worn(tester, Toy.hoops), Skin.bubblegum);

      // The sheet stays, to try another.
      await openSheet(tester, l10n.toyRings);
      await tester.tapAndWait(find.text(l10n.skinBubblegum));
      expect(worn(tester, Toy.rings), Skin.bubblegum);
      await tester.tapAndWait(find.text(l10n.skinSunny));
      await tester.tapAndWait(find.text(l10n.skinBubblegum));
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(l10n.skinBubblegum), findsNothing);
      expect(find.byType(ToyCase), findsNWidgets(Toy.values.length));

      store = await tester.launch();
      expect(store.settings.skins, {'rings': 'bubblegum'});
      expect(worn(tester, Toy.rings), Skin.bubblegum);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      expect(tester.game.skin, Skin.bubblegum);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the sheet opens with the worn one in view, also when it is '
        'the last', (tester) async {
      final store = await tester.launch(size: const Size(360, 640));
      store.pro = true;
      pickSkin(store, Toy.rings, Skin.values.last);
      await tester.pump();
      await openSheet(tester, l10n.toyRings);
      void expectInView() {
        final worn = tester.getRect(find.text(l10n.skinTangerine));
        expect(worn.left, greaterThanOrEqualTo(0));
        expect(worn.right, lessThanOrEqualTo(360));
      }

      expectInView();
      // Also after a look at another tab.
      await tester.tapAndWait(find.text(l10n.tabDecors));
      await tester.tapAndWait(find.text(l10n.tabSkins));
      expectInView();
    });

    testWidgets('a row stays where it is when another one is picked and '
        'another tab is looked at', (tester) async {
      final store = await tester.launch(size: const Size(360, 640));
      store.progress = store.progress.copyWith(roundsDone: 10);
      await openSheet(tester, l10n.toyRings);
      double left() => tester.getRect(find.text(l10n.skinSunny)).left;
      final before = left();
      await tester.tapAndWait(find.text(l10n.skinMint));
      expect(worn(tester, Toy.rings), Skin.mint);
      expect(left(), before);
      for (final tab in [l10n.tabBackdrops, l10n.tabSkins]) {
        await tester.tapAndWait(find.text(tab));
      }
      expect(left(), before);
    });

    testWidgets('a sheet taller than the screen opens at its top', (
      tester,
    ) async {
      final store = await tester.launch();
      store.pro = true;
      pickSkin(store, Toy.rings, Skin.values.last);
      await tester.pump();
      tester.view.physicalSize = const Size(360, 200);
      await tester.pump();
      final button = find.byTooltip(l10n.changeLook(l10n.toyRings));
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tapAndWait(button);
      final sheet = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(sheet.position.maxScrollExtent, greaterThan(0));
      expect(sheet.position.pixels, 0);
    });

    testWidgets('locked ones say why and are not put on', (tester) async {
      final output = FakeOutput();
      final store = await tester.launch(output: output);
      store.progress = store.progress.copyWith(roundsDone: 7);
      await openSheet(tester, l10n.toyRings);
      expect(find.text(l10n.roundsLeft(3)), findsOneWidget);
      expect(proOnSheet, findsNWidgets(proSkins));
      // The Pro skins, and those that milestones open.
      expect(
        find.byIcon(Icons.lock),
        findsNWidgets(proSkins + skinMilestones.length),
      );
      for (final name in [l10n.skinMint, l10n.skinGrape]) {
        output.beats.clear();
        await tester.tapSkin(name);
        expect(output.beats, [locked]);
        expect(worn(tester, Toy.rings), Skin.sunny);
      }
      expect(store.settings.skins, isEmpty);
    });

    testWidgets('a loan that ends in a round is worn back to the shelf', (
      tester,
    ) async {
      final store = await tester.launch();
      borrowSkin(store, Toy.rings, Skin.grape, DateTime.now());
      await tester.pump();
      expect(worn(tester, Toy.rings), Skin.grape);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));

      store.progress = store.progress.copyWith(
        borrowed: (skin: 'grape', until: DateTime.now()),
      );
      await tester.tapAndWait(find.byTooltip(l10n.startOver));
      expect(tester.game.skin, Skin.grape);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
        Skin.grape.caseColor,
      );

      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(worn(tester, Toy.rings), Skin.sunny);
    });

    testWidgets('closed in a round, the app opens without a loan that ended', (
      tester,
    ) async {
      final store = await tester.launch();
      borrowSkin(store, Toy.rings, Skin.grape, DateTime.now());
      await tester.pump();
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      store.progress = store.progress.copyWith(
        borrowed: (skin: 'grape', until: DateTime.now()),
      );
      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.lifecycle(AppLifecycleState.resumed);
      expect(tester.game.skin, Skin.grape);

      await tester.launch();
      expect(tester.game.skin, Skin.sunny);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a loan that ends in the background is over on the shelf and '
        'in its sheet', (tester) async {
      final store = await tester.launch();
      await openSheet(tester, l10n.toyRings);
      const left = Duration(seconds: 1);
      borrowSkin(
        store,
        Toy.rings,
        Skin.grape,
        DateTime.now().subtract(const Duration(hours: 24) - left),
      );
      await tester.pump();
      expect(worn(tester, Toy.rings), Skin.grape);
      // Only the borrowed one has lost its badge.
      expect(proOnSheet, findsNWidgets(proSkins - 1));

      await tester.lifecycle(AppLifecycleState.inactive);
      await tester.runAsync(() => Future<void>.delayed(left));
      await tester.lifecycle(AppLifecycleState.resumed);
      expect(worn(tester, Toy.rings), Skin.sunny);
      expect(proOnSheet, findsNWidgets(proSkins));
    });

    testWidgets('the round that opens mint says so, and only that one', (
      tester,
    ) async {
      final store = await tester.launch();
      store.progress = store.progress.copyWith(roundsDone: 8);
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      final opened = find.text(l10n.skinOpened(l10n.skinMint));
      for (final (round, says) in [
        (9, findsNothing),
        (10, findsOneWidget),
        (11, findsNothing),
      ]) {
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        expect(store.progress.roundsDone, round);
        expect(find.byType(ResultCard), findsOneWidget);
        expect(opened, says, reason: 'round $round');
        await tester.tapAndWait(find.text(l10n.playAgain));
      }
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(worn(tester, Toy.rings), Skin.sunny);

      await openSheet(tester, l10n.toyRings);
      await tester.tapAndWait(find.text(l10n.skinMint));
      expect(worn(tester, Toy.rings), Skin.mint);
    });
  });

  test('a session is a launch, or a return after 30 minutes away', () async {
    final store = await Store.load();
    final sessions = Sessions(store)..start();
    expect(store.progress.sessions, 1);
    DateTime at(int minutes) => DateTime(2026, 12, 25, 8, minutes);

    // Going through inactive, hidden and paused is leaving once.
    sessions
      ..left(at(0))
      ..left(at(20));
    expect(sessions.back(at(29)), isFalse);
    expect(store.progress.sessions, 1);

    // The time away is not added up.
    sessions.left(at(30));
    expect(sessions.back(at(59)), isFalse);

    sessions.left(at(60));
    expect(sessions.back(at(90)), isTrue);
    expect(store.progress.sessions, 2);
    expect(sessions.back(at(200)), isFalse);

    // A clock that was set back counts wrongly, which is accepted.
    sessions.left(at(300));
    expect(sessions.back(at(200)), isFalse);
    expect(store.progress.sessions, 2);

    await pumpEventQueue();
    expect((await Store.load()).progress.sessions, 2);
  });

  group('statistics:', () {
    testWidgets('a round is counted at its first press and at its end', (
      tester,
    ) async {
      final statistics = FakeAnalytics();
      await tester.launch(statistics: statistics);
      List<String> sent() => statistics.lines;
      const start = 'round_start {toy: rings, mode: free}';
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      expect(sent(), isEmpty);
      final corner = tester.getBottomLeft(find.byType(PlayScreen));

      Future<void> press() async {
        tester.game.pointerDown(1, corner);
        await tester.pump(const Duration(milliseconds: 33));
        tester.game.pointerUp(1);
        await tester.pump(const Duration(milliseconds: 33));
      }

      await press();
      await press();
      expect(sent(), [start]);

      // Neither an undo nor coming back to the round starts it again.
      await tester.tap(find.byTooltip(l10n.startOver));
      await tester.pump();
      await tester.tap(find.byTooltip(l10n.undo));
      await press();
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      await press();
      expect(sent(), [start]);

      await tester.tap(find.byTooltip(l10n.startOver));
      await tester.pump();
      await press();
      expect(sent(), [start, start]);

      tester.game.sim
        ..time = 12.34
        ..presses = 9;
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      expect(
        sent().last,
        'round_done {toy: rings, mode: free, seconds: 12.3, pumps: 9}',
      );
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the switch of the settings stops them and is kept', (
      tester,
    ) async {
      final statistics = FakeAnalytics();
      var store = await tester.launch(statistics: statistics);
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      expect(statistics.enabled, isTrue);
      await tester.tapAndWait(find.text(l10n.settingStatistics));
      expect(statistics.enabled, isFalse);
      expect(statistics.resets, 1);

      store = await tester.launch(statistics: statistics);
      expect(store.settings.statistics, isFalse);
      expect(statistics.enabled, isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the Pro page is counted with the way that led to it', (
      tester,
    ) async {
      final statistics = FakeAnalytics();
      final store = await tester.launch(statistics: statistics);
      store.progress = store.progress.copyWith(sessions: proCardSessions);
      await tester.pump();

      await tester.tapAndWait(find.text(l10n.shelfPro));
      await tester.tapAndWait(find.byTooltip(back));

      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      await tester.tapAndWait(find.text(l10n.settingRemoveAds));
      await tester.tapAndWait(find.byTooltip(back));
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

      await tester.tapAndWait(find.byTooltip(l10n.tankLabOf(l10n.toyRings)));
      await tester.tapAndWait(find.byTooltip(back));

      await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
      await tester.tapSkin(l10n.skinGrape);
      await tester.tapAndWait(find.text(l10n.skinUnlock));
      await tester.tapAndWait(find.text(l10n.proBuy(r'$3.99')));

      expect(statistics.lines, [
        'pro_view {source: shelf}',
        'pro_view {source: settings}',
        'pro_view {source: lab}',
        'pro_view {source: skin}',
        'pro_purchase {source: skin}',
      ]);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('Pro:', () {
    const price = r'$3.99';
    final buy = find.text(l10n.proBuy(price));

    Future<void> openFromSettings(WidgetTester tester) async {
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      await tester.tapAndWait(find.text(l10n.settingRemoveAds));
      expect(find.byType(ProScreen), findsOneWidget);
    }

    bool enabled(WidgetTester tester, String label) =>
        tester
            .widget<ButtonStyleButton>(
              find.ancestor(
                of: find.text(label),
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed !=
        null;

    testWidgets('every launch is a session, a short time away is not', (
      tester,
    ) async {
      final billing = FakeBilling();
      var store = await tester.launch(billing: billing);
      expect(store.progress.sessions, 1);
      expect(billing.asked, 1);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        await tester.lifecycle(state);
      }
      expect(store.progress.sessions, 1);
      expect(billing.asked, 1);

      // The tutorial of a first launch is in session one as well.
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      store = await tester.launch();
      expect(find.byType(TutorialScreen), findsOneWidget);
      expect(store.progress.sessions, 1);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('the shelf offers it from the third session, and not to an '
        'owner', (tester) async {
      for (final session in [1, 2]) {
        final store = await tester.launch();
        expect(store.progress.sessions, session);
        expect(find.text(l10n.shelfPro), findsNothing);
      }
      await tester.launch();
      expect(find.text(l10n.shelfPro), findsOneWidget);
      expect(find.textContaining(price), findsNothing);

      // Back leads to the shelf.
      final output = FakeOutput();
      await tester.launch(output: output);
      await tester.tapAndWait(find.text(l10n.shelfPro));
      expect(output.beats, [
        [(15, 60)],
      ]);
      expect(find.byType(ProScreen), findsOneWidget);
      await tester.tapAndWait(find.byTooltip(back));
      expect(find.byType(ProScreen), findsNothing);
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);

      final store = await tester.launch(
        billing: FakeBilling()..owned = Ownership.owned,
      );
      await tester.pump();
      expect(store.progress.sessions, 5);
      expect(store.pro, isTrue);
      expect(find.text(l10n.shelfPro), findsNothing);
    });

    testWidgets(
      'bought on its page, it is on at once and the settings say so',
      (tester) async {
        final billing = FakeBilling();
        var store = await tester.launch(billing: billing);
        await openFromSettings(tester);
        expect(find.text(l10n.proNoAds), findsOneWidget);
        expect(find.text(l10n.proSkins), findsOneWidget);
        expect(find.text(l10n.proLab), findsOneWidget);
        expect(find.text(l10n.proOnce), findsOneWidget);
        expect(find.text(l10n.restorePurchases), findsOneWidget);

        await tester.tapAndWait(buy);
        expect(store.pro, isTrue);
        expect(find.text(l10n.proOwned), findsOneWidget);
        expect(buy, findsNothing);
        expect(find.text(l10n.restorePurchases), findsNothing);
        expect(find.byType(SnackBar), findsNothing);

        // Back leads to the settings, where the entry still opens the page.
        await tester.tapAndWait(find.byTooltip(back));
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.text(l10n.settingRemoveAds), findsNothing);
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        await tester.tapAndWait(find.text(l10n.proOwned));
        expect(find.byType(ProScreen), findsOneWidget);

        store = await tester.launch(billing: billing);
        await tester.pump();
        expect(store.pro, isTrue);
      },
    );

    testWidgets('while the price loads, the page cannot buy', (tester) async {
      final billing = FakeBilling()..priceTag = '99.000 ₫';
      await tester.launch(billing: billing);
      final slow = billing.hold = Completer();
      await openFromSettings(tester);
      expect(find.text(l10n.proLoading), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(enabled(tester, l10n.proLoading), isFalse);
      expect(enabled(tester, l10n.restorePurchases), isTrue);

      slow.complete();
      await tester.pump();
      expect(find.text(l10n.proBuy('99.000 ₫')), findsOneWidget);
      expect(enabled(tester, l10n.proBuy('99.000 ₫')), isTrue);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('without a network the page says so, asks again on request, '
        'and the game still plays', (tester) async {
      final billing = FakeBilling()..offline = true;
      final store = await tester.launch(
        billing: billing,
        size: const Size(360, 800),
      );
      await openFromSettings(tester);
      expect(find.text(l10n.proUnavailable), findsOneWidget);
      expect(buy, findsNothing);

      // Still no network: the spinner, then the message again.
      final slow = billing.hold = Completer();
      await tester.tap(find.text(l10n.retry));
      await tester.pump();
      expect(find.text(l10n.proLoading), findsOneWidget);
      expect(find.text(l10n.proUnavailable), findsNothing);
      slow.complete();
      await tester.pump();
      expect(find.text(l10n.proUnavailable), findsOneWidget);

      billing
        ..hold = null
        ..offline = false;
      await tester.tapAndWait(find.text(l10n.retry));
      expect(buy, findsOneWidget);
      expect(find.text(l10n.proUnavailable), findsNothing);

      // Opened again, the page asks for the price again.
      billing.offline = true;
      await tester.tapAndWait(find.byTooltip(back));
      await tester.tapAndWait(find.text(l10n.settingRemoveAds));
      expect(find.text(l10n.proUnavailable), findsOneWidget);

      await tester.tapAndWait(find.byTooltip(back));
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      expect(find.byType(PlayScreen), findsOneWidget);
      expect(store.pro, isFalse);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a cancelled purchase shows nothing, a failed one a short '
        'message, and neither changes anything', (tester) async {
      final billing = FakeBilling()..outcome = BillingEvent.canceled;
      final store = await tester.launch(billing: billing);
      await openFromSettings(tester);
      await tester.tapAndWait(buy);
      expect(find.byType(SnackBar), findsNothing);
      expect(buy, findsOneWidget);
      expect(enabled(tester, l10n.proBuy(price)), isTrue);

      for (final outcome in [BillingEvent.failed, null]) {
        billing.outcome = outcome;
        await tester.tapAndWait(buy);
        expect(find.text(l10n.proBuyFailed), findsOneWidget);
        final message = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(message.action, isNull);
        expect(message.duration, const Duration(seconds: 4));
        expect(store.pro, isFalse);
        expect(enabled(tester, l10n.proBuy(price)), isTrue);
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(SnackBar), findsNothing);
      }

      // It failed because the store account owns Pro already.
      billing
        ..outcome = BillingEvent.failed
        ..owned = Ownership.owned;
      await tester.tapAndWait(buy);
      expect(find.text(l10n.proRestored), findsOneWidget);
      expect(find.text(l10n.proOwned), findsOneWidget);
      expect(store.pro, isTrue);
    });

    testWidgets('a purchase that waits for approval is said on the page, and '
        'Pro comes by itself', (tester) async {
      final billing = FakeBilling()..outcome = BillingEvent.pending;
      final store = await tester.launch(
        billing: billing,
        size: const Size(360, 800),
      );
      await openFromSettings(tester);
      await tester.tapAndWait(buy);
      expect(find.text(l10n.proPending), findsOneWidget);
      expect(enabled(tester, l10n.proBuy(price)), isFalse);
      expect(find.byType(SnackBar), findsNothing);
      expect(store.pro, isFalse);

      // Approved while the player is back in the settings: no message.
      await tester.tapAndWait(find.byTooltip(back));
      billing
        ..owned = Ownership.owned
        ..say(BillingEvent.changed);
      await tester.pump();
      await tester.pump();
      expect(store.pro, isTrue);
      expect(find.text(l10n.proOwned), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('restoring says what the store answered, on its page and in '
        'the settings', (tester) async {
      final billing = FakeBilling();
      final output = FakeOutput();
      final store = await tester.launch(
        billing: billing,
        output: output,
        // The test font is wide, and the Pro page is higher with it.
        size: const Size(360, 800),
      );
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));

      Future<void> restore(String says) async {
        output.beats.clear();
        await tester.tapAndWait(find.text(l10n.restorePurchases));
        expect(output.beats, [
          [(15, 60)],
        ]);
        expect(
          find.descendant(of: find.byType(SnackBar), matching: find.text(says)),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(SnackBar), findsNothing);
      }

      for (final page in ['settings', 'Pro']) {
        billing.offline = false;
        if (page == 'Pro') {
          await tester.tapAndWait(find.text(l10n.settingRemoveAds));
        }
        await restore(l10n.proNothingToRestore);
        billing.owned = Ownership.pending;
        await restore(l10n.proPending);
        billing
          ..owned = Ownership.none
          ..offline = true;
        await restore(l10n.proUnavailable);
        expect(store.pro, isFalse);
      }

      billing
        ..offline = false
        ..owned = Ownership.owned;
      await restore(l10n.proRestored);
      expect(store.pro, isTrue);
      expect(find.text(l10n.proOwned), findsOneWidget);

      // The settings still restore for an owner.
      await tester.tapAndWait(find.byTooltip(back));
      await restore(l10n.proRestored);
      expect(billing.synced, 8);
    });

    testWidgets('a locked Pro skin leads to the page, and back to its sheet', (
      tester,
    ) async {
      final output = FakeOutput();
      final store = await tester.launch(output: output);
      Skin worn() =>
          tester.widgetList<ToyCase>(find.byType(ToyCase)).first.skin;
      final offer = find.text(l10n.skinIsPro(l10n.skinGrape));

      await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
      expect(find.text(l10n.skinUnlock), findsNothing);
      await tester.tapAndWait(find.text(l10n.skinMint));
      expect(find.text(l10n.skinUnlock), findsNothing);

      // The offer stays while other skins are tried.
      await tester.tapSkin(l10n.skinGrape);
      expect(offer, findsOneWidget);
      await tester.tapSkin(l10n.skinBubblegum);
      expect(offer, findsOneWidget);
      expect(worn(), Skin.bubblegum);

      output.beats.clear();
      await tester.tapAndWait(find.text(l10n.skinUnlock));
      expect(output.beats, [
        [(15, 60)],
      ]);
      expect(find.byType(ProScreen), findsOneWidget);
      await tester.tapAndWait(find.text(l10n.proBuy(price)));
      expect(store.pro, isTrue);

      // The sheet is still open below, and the skin can be picked at once.
      await tester.tapAndWait(find.byTooltip(back));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(offer, findsNothing);
      // Pro opens none of those that milestones open.
      expect(find.byIcon(Icons.lock), findsNWidgets(skinMilestones.length));
      await tester.tapSkin(l10n.skinGrape);
      expect(worn(), Skin.grape);

      // A closed sheet forgets the offer.
      store.pro = false;
      await tester.pump();
      expect(offer, findsOneWidget);
      await tester.tapAt(const Offset(180, 1));
      await tester.play(1);
      await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
      expect(offer, findsNothing);
    });

    testWidgets('a refund in a round is felt back on the shelf, without a '
        'message, and Pro brings the skin back', (tester) async {
      final billing = FakeBilling()..owned = Ownership.owned;
      final store = await tester.launch(billing: billing);
      await tester.pump();
      Skin worn() =>
          tester.widgetList<ToyCase>(find.byType(ToyCase)).first.skin;
      pickSkin(store, Toy.rings, Skin.grape);
      await tester.pump();
      expect(worn(), Skin.grape);

      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      billing
        ..owned = Ownership.none
        ..say(BillingEvent.changed);
      await tester.pump();
      expect(store.pro, isFalse);
      await tester.tapAndWait(find.byTooltip(l10n.startOver));
      expect(tester.game.skin, Skin.grape);
      expect(find.byType(SnackBar), findsNothing);

      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(worn(), Skin.sunny);
      expect(store.settings.skins, {'rings': 'grape'});

      billing
        ..owned = Ownership.owned
        ..say(BillingEvent.changed);
      await tester.pump();
      await tester.pump();
      expect(worn(), Skin.grape);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('ads:', () {
    const interstitial = FullScreenAd.interstitial;
    const rewarded = FullScreenAd.rewarded;
    final banner = find.byKey(FakeAds.banner);

    /// What the ad rules take for the time.
    late DateTime now;
    DateTime clock() => now;
    setUp(() => now = DateTime(2026, 12, 26, 9));

    /// Storage of a player whose next launch is session two.
    void secondSession({Map<String, Object?>? round}) =>
        SharedPreferencesAsyncPlatform
            .instance = InMemorySharedPreferencesAsync.withData({
          'progress': jsonEncode({'v': 1, 'tutorialSeen': true, 'sessions': 1}),
          if (round != null)
            'rounds': jsonEncode({
              'v': 1,
              'playing': 'hoops.free',
              'unfinished': {'hoops.free': round},
            }),
        });

    Future<void> systemBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    bool enabled(WidgetTester tester, String label) =>
        tester
            .widget<ButtonStyleButton>(
              find.ancestor(
                of: find.text(label),
                matching: find.bySubtype<ButtonStyleButton>(),
              ),
            )
            .onPressed !=
        null;

    testWidgets('the shelf keeps room for the banner, and nothing moves when '
        'it arrives', (tester) async {
      final sdk = FakeAds();
      final loading = sdk.loading = Completer();
      final store = await tester.launch(sdk: sdk);
      store.progress = store.progress.copyWith(sessions: proCardSessions);
      await tester.pump();
      final slot = tester.getRect(find.byType(AdSlot));
      expect(slot, const Rect.fromLTRB(0, 582, 360, 640));
      expect(banner, findsNothing);
      final shelf = [
        for (final part in [find.byType(ToyCase), find.text(l10n.shelfPro)])
          tester.getRect(part.first),
      ];

      loading.complete();
      await tester.pump();
      await tester.pump();
      expect(tester.getRect(banner), const Rect.fromLTRB(20, 590, 340, 640));
      expect(tester.getRect(find.byType(AdSlot)), slot);
      expect([
        for (final part in [find.byType(ToyCase), find.text(l10n.shelfPro)])
          tester.getRect(part.first),
      ], shelf);

      // Clear of every button, so that no ad is tapped by accident: also of
      // the last card, with the shelf scrolled all the way down.
      final card = find.ancestor(
        of: find.text(l10n.shelfPro),
        matching: find.byType(GestureDetector),
      );
      await tester.ensureVisible(card.first);
      await tester.pump();
      expect(card.first.hitTestable(), findsOneWidget);
      expect(
        tester.getRect(banner).top - tester.getRect(card.first).bottom,
        greaterThanOrEqualTo(16),
      );
    });

    testWidgets('a page over the shelf takes the banner away, the skin sheet '
        'does not', (tester) async {
      final sdk = FakeAds();
      await tester.launch(sdk: sdk);
      expect(banner, findsOneWidget);

      await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
      await tester.tapSkin(l10n.skinGrape);
      expect(banner, findsOneWidget);
      expect(sdk.count('disposeBanner'), 0);

      // The Pro page lies on the sheet.
      await tester.tapAndWait(find.text(l10n.skinUnlock));
      expect(banner, findsNothing);
      expect(sdk.count('disposeBanner'), 1);
      await tester.tapAndWait(find.byTooltip(back));
      expect(find.text(l10n.skinUnlock), findsOneWidget);
      expect(banner, findsOneWidget);
      await systemBack(tester);

      for (final (open, close) in [
        (find.byTooltip(l10n.settingsTitle), find.byTooltip(l10n.backToShelf)),
        (find.byIcon(Icons.trip_origin), find.byTooltip(l10n.backToShelf)),
      ]) {
        await tester.tapAndWait(open);
        expect(banner, findsNothing);
        await tester.tapAndWait(close);
        expect(banner, findsOneWidget);
      }
      expect(sdk.count('loadBanner'), 4);
      expect(sdk.count('disposeBanner'), 3);
      expect(sdk.count('start'), 1);
    });

    testWidgets('a narrow screen has no slot and loads no banner', (
      tester,
    ) async {
      final sdk = FakeAds();
      await tester.launch(sdk: sdk, size: const Size(319, 640));
      expect(find.byType(AdSlot), findsNothing);
      expect(sdk.calls, contains('start'));
      expect(sdk.calls, isNot(contains('loadBanner')));
    });

    testWidgets('an owner of Pro has no slot, and buying Pro takes the banner '
        'away at once', (tester) async {
      final sdk = FakeAds();
      final billing = FakeBilling();
      await tester.launch(sdk: sdk, billing: billing);
      expect(banner, findsOneWidget);
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      await tester.tapAndWait(find.text(l10n.settingRemoveAds));
      await tester.tapAndWait(find.text(l10n.proBuy(r'$3.99')));
      await tester.tapAndWait(find.byTooltip(back));
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));
      expect(find.byType(AdSlot), findsNothing);
      expect(sdk.count('loadBanner'), 1);

      // At the next launch the SDK does not start, also in a later session
      // after a finished round.
      final later = FakeAds();
      await tester.launch(sdk: later, billing: billing, clock: clock);
      await tester.pump();
      expect(find.byType(AdSlot), findsNothing);
      now = now.add(const Duration(minutes: 5));
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(later.calls, isNot(contains('start')));
      expect(later.shown, isEmpty);
    });

    for (final (way, leave) in [
      ('its button', (WidgetTester t) => t.tapAndWait(find.text(l10n.toShelf))),
      (
        'the arrow',
        (WidgetTester t) => t.tapAndWait(find.byTooltip(l10n.backToShelf)),
      ),
      ('the Back of the system', systemBack),
    ]) {
      testWidgets('leaving the result card by $way shows an interstitial', (
        tester,
      ) async {
        secondSession();
        final sdk = FakeAds();
        await tester.launch(sdk: sdk, clock: clock);
        now = now.add(const Duration(minutes: 3));
        await tester.tapAndWait(find.byIcon(Icons.trip_origin));
        tester.game.done.value = true;
        await tester.pump(Motion.finale);
        expect(find.byType(ResultCard), findsOneWidget);
        expect(sdk.shown, isEmpty);

        await leave(tester);
        expect(sdk.shown, [interstitial]);
        expect(find.byType(PlayScreen), findsNothing);
        expect(find.text(l10n.shelfSubtitle), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('no interstitial for playing again, for leaving a round that '
        'is not over, or for the tutorial', (tester) async {
      secondSession();
      final sdk = FakeAds();
      await tester.launch(sdk: sdk, clock: clock);
      now = now.add(const Duration(minutes: 3));

      // In the middle of a round.
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

      // Again from the result card, and then out of the new round.
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      await tester.tapAndWait(find.text(l10n.playAgain));
      await systemBack(tester);

      // While the last piece still falls: the round ends without its card.
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      final sim = tester.game.sim..presses = 3;
      for (final piece in sim.pieces) {
        piece.scored = piece.landed = true;
      }
      sim.pieces.first.landed = false;
      sim.pieces.first.body.setTransform(
        Vector2(pegs[0].x, pegs[0].top - 0.5),
        const Rot.identity(),
      );
      await tester.pump(const Duration(milliseconds: 33));
      await tester.tapAndWait(find.byTooltip(l10n.backToShelf));

      // While the bubbles rise, before the card has come.
      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      tester.game.done.value = true;
      await tester.pump(const Duration(milliseconds: 750));
      await tester.tap(find.byTooltip(l10n.backToShelf));
      while (find.byType(PlayScreen).evaluate().isNotEmpty) {
        await tester.pump(const Duration(milliseconds: 33));
        expect(find.byType(ResultCard), findsNothing);
      }

      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      await tester.tapAndWait(find.text(l10n.settingTutorial));
      await tester.landRing();
      expect(find.text(l10n.tutorialDone), findsOneWidget);
      await tester.tapAndWait(find.text(l10n.toShelf));

      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      expect(sdk.loaded, contains(interstitial));
      expect(sdk.shown, isEmpty);
    });

    testWidgets('opened in a round, the app asks nothing of the ad SDK until '
        'the shelf, and shows no interstitial on the way there', (
      tester,
    ) async {
      secondSession(round: hoopsRound());
      final sdk = FakeAds();
      await tester.launch(sdk: sdk, clock: clock);
      expect(find.byType(PlayScreen), findsOneWidget);
      now = now.add(const Duration(minutes: 10));
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      expect(find.byType(ResultCard), findsOneWidget);
      expect(sdk.calls, isEmpty);

      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(sdk.shown, isEmpty);
      expect(sdk.calls, contains('start'));
      expect(banner, findsOneWidget);
    });

    testWidgets('at the first launch the consent form waits for the shelf '
        'after the tutorial', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final sdk = FakeAds()..eea = true;
      await tester.launch(sdk: sdk);
      expect(find.byType(TutorialScreen), findsOneWidget);
      await tester.play(1);
      expect(sdk.calls, isEmpty);

      await tester.tapAndWait(find.text(l10n.tutorialSkip));
      expect(sdk.forms, 1);
      expect(banner, findsOneWidget);
    });

    testWidgets('a locked Pro skin is borrowed for 24 hours by watching an '
        'ad', (tester) async {
      final sdk = FakeAds();
      final loading = sdk.loading = Completer();
      final store = await tester.launch(sdk: sdk);
      loading.complete();
      await tester.pump();

      await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
      expect(sdk.calls, isNot(contains('load rewarded')));
      final slow = sdk.loading = Completer();
      await tester.tapSkin(l10n.skinGrape);
      expect(find.text(l10n.skinIsPro(l10n.skinGrape)), findsOneWidget);
      expect(find.byIcon(Icons.smart_display), findsOneWidget);
      expect(sdk.count('load rewarded'), 1);

      // Tapped before the ad is there, the button waits for it.
      await tester.tap(find.text(l10n.skinBorrow));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(enabled(tester, l10n.skinBorrow), isFalse);
      expect(sdk.shown, isEmpty);

      final playing = sdk.playing = Completer();
      slow.complete();
      await tester.pump();
      expect(sdk.shown, [rewarded]);
      expect(store.progress.borrowed, isNull);

      playing.complete();
      await tester.pump();
      await tester.pump();
      final toy = tester.widget<ToyCase>(find.byType(ToyCase).first);
      expect(toy.skin, Skin.grape);
      expect(store.progress.borrowed!.skin, 'grape');
      expect(store.ads.loans, 1);
      expect(find.text(l10n.skinHoursLeft(24)), findsOneWidget);
      expect(find.text(l10n.skinBorrow), findsNothing);
      // The other Pro skins and those that milestones open stay locked.
      expect(
        find.byIcon(Icons.lock),
        findsNWidgets(proSkins - 1 + skinMilestones.length),
      );
    });

    testWidgets('without an ad the sheet says so, an ad closed early lends '
        'nothing, and three loans are all of a day', (tester) async {
      final sdk = FakeAds()..none.add(rewarded);
      final store = await tester.launch(sdk: sdk);
      await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
      await tester.tapSkin(l10n.skinGrape);
      await tester.tapAndWait(find.text(l10n.skinBorrow));
      expect(find.text(l10n.adUnavailable), findsOneWidget);
      expect(enabled(tester, l10n.skinBorrow), isTrue);
      expect(find.byType(SnackBar), findsNothing);

      sdk
        ..none.clear()
        ..earns = false;
      await tester.tapAndWait(find.text(l10n.skinBorrow));
      expect(sdk.shown, [rewarded]);
      expect(find.text(l10n.adUnavailable), findsNothing);
      expect(find.text(l10n.skinIsPro(l10n.skinGrape)), findsOneWidget);
      expect(store.progress.borrowed, isNull);
      expect(store.ads.loans, 0);

      sdk.earns = true;
      for (var loan = 1; loan <= loansPerDay; loan++) {
        await tester.tapAndWait(find.text(l10n.skinBorrow));
        expect(store.ads.loans, loan);
        expect(find.text(l10n.skinHoursLeft(24)), findsOneWidget);
        // The loan runs out, and the offer is back.
        store.progress = store.progress.copyWith(
          borrowed: (skin: 'grape', until: DateTime.now()),
        );
        await tester.pump();
      }
      expect(find.text(l10n.skinBorrow), findsNothing);
      expect(enabled(tester, l10n.skinNoLoansLeft), isFalse);
      expect(enabled(tester, l10n.skinUnlock), isTrue);
    });

    testWidgets('the settings open the consent form again, only where UMP '
        'asks for that', (tester) async {
      await tester.launch();
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      expect(find.text(l10n.settingPrivacy), findsNothing);

      final sdk = FakeAds()..eea = true;
      final output = FakeOutput();
      await tester.launch(sdk: sdk, output: output);
      await tester.tapAndWait(find.byTooltip(l10n.settingsTitle));
      output.beats.clear();
      await tester.tapAndWait(find.text(l10n.settingPrivacy));
      expect(sdk.privacyForms, 1);
      expect(output.beats, [
        [(15, 60)],
      ]);
    });

    testWidgets('an ad SDK that fails leaves the game alone', (tester) async {
      secondSession();
      final sdk = FakeAds()..offline = true;
      await tester.launch(sdk: sdk, clock: clock);
      now = now.add(const Duration(minutes: 3));
      expect(tester.getSize(find.byType(AdSlot)).height, 58);
      expect(banner, findsNothing);

      await tester.tapAndWait(find.byIcon(Icons.trip_origin));
      tester.game.done.value = true;
      await tester.pump(Motion.finale);
      await tester.tapAndWait(find.text(l10n.toShelf));
      expect(find.text(l10n.shelfSubtitle), findsOneWidget);
      expect(sdk.count('updateConsent'), 2);

      await tester.tapAndWait(find.byTooltip(l10n.changeLook(l10n.toyRings)));
      await tester.tapSkin(l10n.skinGrape);
      await tester.tapAndWait(find.text(l10n.skinBorrow));
      expect(find.text(l10n.adUnavailable), findsOneWidget);
      expect(sdk.calls, isNot(contains('start')));
    });
  });
}
