import 'dart:convert';

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketwatertoys/l10n/app_localizations_en.dart';
import 'package:pocketwatertoys/main.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:pocketwatertoys/sim.dart';
import 'package:pocketwatertoys/tank_game.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final l10n = AppLocalizationsEn();

/// A hoops round with one ball in a net, two presses and some time played.
Map<String, Object?> hoopsRound() {
  final sim = TankSim(Toy.hoops);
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

extension on WidgetTester {
  /// Starts the app as a new process would, on what is in storage.
  Future<Store> launch() async {
    view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(view.reset);
    await pumpWidget(const SizedBox());
    final store = (await runAsync(() async {
      await pumpEventQueue();
      return Store.load();
    }))!;
    await pumpWidget(PocketWaterToysApp(store: store));
    await pump();
    return store;
  }

  TankGame get game =>
      widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>)).game!;

  Future<void> tapAndWait(Finder finder) async {
    await tap(finder);
    await pump();
    await pump(const Duration(seconds: 1));
  }

  Future<void> lifecycle(AppLifecycleState state) async {
    binding.handleAppLifecycleStateChanged(state);
    await pump();
  }
}

void main() {
  setUpAll(initializeForge2D);

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('closed in a round, the app opens in that round', (tester) async {
    final round = hoopsRound();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          'rounds': jsonEncode({
            'v': 1,
            'playing': 'hoops',
            'byToy': {'hoops': round},
          }),
        });

    var store = await tester.launch();
    expect(find.byType(PlayScreen), findsOneWidget);
    expect(tester.game.toy, Toy.hoops);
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
    expect(store.rounds.byToy['hoops']!['presses'], 2);

    // Closed on the shelf, it opens on the shelf, and the toy keeps its round.
    store = await tester.launch();
    expect(find.byType(PlayScreen), findsNothing);
    await tester.tapAndWait(find.byIcon(Icons.sports_basketball));
    expect(tester.game.sim.presses, 2);
    expect(find.text('1 / 8'), findsOneWidget);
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
    expect(store.rounds.byToy, isEmpty);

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
      expect(store.rounds.playing, 'rings');
      expect(store.rounds.byToy['rings']!['presses'], 1);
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
    expect(store.rounds.byToy, contains('rings'));

    await tester.tap(find.byTooltip(l10n.startOver));
    expect(store.rounds.byToy, isEmpty);
    expect(store.rounds.playing, isNull);

    await tester.lifecycle(AppLifecycleState.inactive);
    await tester.lifecycle(AppLifecycleState.resumed);
    expect(store.rounds.byToy, contains('rings'));
    tester.game.done.value = true;
    await tester.pump();
    expect(store.rounds.byToy, isEmpty);

    // Nothing is stored for a finished round, and the shelf counts it.
    await tester.lifecycle(AppLifecycleState.inactive);
    await tester.lifecycle(AppLifecycleState.resumed);
    await tester.tapAndWait(find.text(l10n.toShelf));
    expect(store.rounds.byToy, isEmpty);
    expect(find.text(Session.summary), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
