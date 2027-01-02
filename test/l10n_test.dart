import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forge2d/forge2d.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketwatertoys/app/album.dart';
import 'package:pocketwatertoys/app/archive.dart';
import 'package:pocketwatertoys/app/backdrops.dart';
import 'package:pocketwatertoys/app/challenges.dart';
import 'package:pocketwatertoys/app/decors.dart';
import 'package:pocketwatertoys/app/medals.dart';
import 'package:pocketwatertoys/app/pro.dart';
import 'package:pocketwatertoys/app/result.dart';
import 'package:pocketwatertoys/app/skins.dart';
import 'package:pocketwatertoys/app/tank_lab.dart';
import 'package:pocketwatertoys/app/tank_view.dart';
import 'package:pocketwatertoys/app/tutorial_game.dart';
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/medals.dart';
import 'package:pocketwatertoys/game/daily.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/game/tank_game.dart';
import 'package:pocketwatertoys/l10n/app_localizations.dart';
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
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_ads.dart';
import 'fake_analytics.dart';
import 'fake_billing.dart';
import 'fake_output.dart';

// The default test font is far wider than a real one, so load the real one.
Future<void> loadRoboto() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Bold', 'Black']) {
    final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  late final Store store;

  setUpAll(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await Store.load();
    store.progress = store.progress.copyWith(tutorialSeen: true);
    await initializeForge2D();
    await loadRoboto();
  });

  test('every .arb file has the same keys', () {
    Set<String> keys(String locale) => {
      for (final key in (jsonDecode(
        File('lib/l10n/app_$locale.arb').readAsStringSync(),
      ) as Map<String, dynamic>).keys)
        if (!key.startsWith('@')) key,
    };
    for (final locale in AppLocalizations.supportedLocales) {
      expect(keys('$locale'), keys('en'), reason: '$locale');
    }
  });

  // iOS offers only the languages it lists, each with its own permission text.
  test('iOS knows every language', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final project = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();
    for (final locale in AppLocalizations.supportedLocales) {
      // app_pt.arb holds the Portuguese of Brazil.
      final ios = '$locale' == 'pt' ? 'pt-BR' : '$locale';
      expect(plist, contains('<string>$ios</string>'), reason: ios);
      expect(project, contains('$ios.lproj/InfoPlist.strings'), reason: ios);
      expect(
        File('ios/Runner/$ios.lproj/InfoPlist.strings').readAsStringSync(),
        contains('NSPhotoLibraryAddUsageDescription'),
        reason: ios,
      );
    }
  });

  test('all nine languages are there', () {
    expect(
      {for (final locale in AppLocalizations.supportedLocales) '$locale'},
      {'de', 'en', 'es', 'fr', 'id', 'ja', 'ko', 'pt', 'vi'},
    );
  });

  test('widgets hold no literal text', () {
    final literal = RegExp(
      r'''(\bText\(|\b(?:label|tooltip|title|semanticLabel):)\s*(['"])[^'"$]*[A-Za-z]''',
    );
    final found = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart') && !f.path.contains('l10n/'))
          for (final m in literal.allMatches(f.readAsStringSync()))
            '${f.path}: ${m[0]}',
    ];
    expect(found, isEmpty);
  });

  // An overflow anywhere fails the test. Text 1.4 times as large is also 1.4
  // times as long, which covers the 40% growth the layout has to survive.
  for (final (i, locale) in AppLocalizations.supportedLocales.indexed) {
    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 800), 1.4),
    ]) {
      testWidgets('$locale fits ${size.width}x${size.height} at $scale', (
        tester,
      ) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        tester.platformDispatcher
          ..localesTestValue = [locale]
          ..textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        // The tests share a store: each has a day of its own, with no streak.
        final now = DateTime(2027, 1 + i, scale > 1 ? 20 : 10);

        // Easy records and the round that opens mint, so that the result card
        // is at its fullest; a late session, so that the shelf offers Pro.
        store.progress = store.progress.copyWith(
          roundsDone: skinMilestones[Skin.mint]!.count - 1,
          sessions: proCardSessions,
          borrowed: (skin: 'grape', until: DateTime.now()),
        );
        store.ads = store.ads.copyWith(loans: 0);
        final billing = FakeBilling()..outcome = BillingEvent.pending;
        // Where the law asks for consent, the settings have one entry more.
        final sdk = FakeAds()..eea = true;
        final analytics = Analytics(store, FakeAnalytics(), collect: true);
        final ads = Ads(store, sdk, analytics);
        store.records = store.records.copyWith(
          bestSeconds: {'rings.free': 9999},
          bestPresses: {'rings.free': 9999},
        );

        await tester.pumpWidget(
          PocketWaterToysApp(
            store: store,
            feedback: app.Feedback(store, FakeOutput()),
            purchases: Purchases(store, billing, analytics),
            ads: ads,
            analytics: analytics,
            share: (_, _) async {},
            clock: () => now,
          ),
        );
        await tester.pump();
        expect(find.text(l10n.shelfSubtitle), findsOneWidget);
        expect(find.text(l10n.shelfPro), findsOneWidget);
        // Large text leaves room for fewer skins: the row is scrolled.
        Future<void> tapSkin(String skin) async {
          await tester.ensureVisible(find.text(skin));
          await tester.pump();
          await tester.tap(find.text(skin));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        Future<void> tap(Finder finder) async {
          // The two tiers of the shelf push its cards below the screen.
          // Only there: on another page a button out of view is a fault.
          final onShelf = find.ancestor(
            of: finder,
            matching: find.byType(ShelfScreen),
          );
          if (finder.hitTestable().evaluate().isEmpty &&
              onShelf.evaluate().isNotEmpty) {
            await tester.ensureVisible(finder);
            await tester.pump();
          }
          await tester.tap(finder);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        // The toy stays in view above the sheet with its skins. The offer of
        // a locked skin makes the sheet higher: large text may then cover the
        // two buttons of the toy, never its window.
        double clear(int toy) =>
            tester.getRect(find.byType(BottomSheet)).top -
            tester.getRect(find.byType(ToyCase).at(toy)).bottom;
        final offerClear = scale > 1
            ? -(Space.md + ToyCaseTokens.button + Space.sm)
            : 0.0;
        double row(String label) => tester.getCenter(find.text(label)).dy;
        // At the normal text size the two buttons of a toy share a row.
        void expectOneRow() {
          if (scale > 1) return;
          expect(
            tester.getCenter(find.text(l10n.today).first).dy,
            tester.getCenter(find.byIcon(Icons.palette).first).dy,
          );
        }

        expectOneRow();
        // A name may take two lines, but no word of it breaks.
        void expectWholeWords(String text) {
          final name = tester.renderObject<RenderParagraph>(find.text(text));
          expect(
            name.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(name.constraints.maxWidth),
            reason: text,
          );
        }

        Future<void> close() async {
          await tester.tapAt(const Offset(180, 1));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(BottomSheet), findsNothing);
        }

        for (final (i, name) in [l10n.toyRings, l10n.toyHoops].indexed) {
          await tap(find.byTooltip(l10n.changeLook(name)));
          expect(find.text(l10n.roundsLeft(1)), findsOneWidget);
          for (final skin in Skin.values) {
            expectWholeWords(skinName(l10n, skin));
          }
          expect(clear(i), greaterThanOrEqualTo(0));
          sdk.none.add(FullScreenAd.rewarded);
          await tapSkin(l10n.skinGrape);
          expect(find.text(l10n.skinIsPro(l10n.skinGrape)), findsOneWidget);
          expect(clear(i), greaterThanOrEqualTo(offerClear));
          // On a small phone the two buttons share a row.
          if (scale == 1) expect(row(l10n.skinUnlock), row(l10n.skinBorrow));

          // Without an ad, then without a loan left today.
          await tap(find.text(l10n.skinBorrow));
          expect(find.text(l10n.adUnavailable), findsOneWidget);
          expect(clear(i), greaterThanOrEqualTo(offerClear));
          sdk.none.clear();
          for (var loan = 0; loan < loansPerDay; loan++) {
            await ads.watchForLoan(() {});
          }
          await tester.pump();
          expect(find.text(l10n.skinNoLoansLeft), findsOneWidget);
          expect(clear(i), greaterThanOrEqualTo(offerClear));
          if (scale == 1) {
            expect(row(l10n.skinUnlock), row(l10n.skinNoLoansLeft));
          }
          store.ads = store.ads.copyWith(loans: 0);
          await close();
        }

        // The third toy stands on the tier below. The shelf scrolls to its
        // button, and then lifts the toy above its sheet.
        expectWholeWords(l10n.toyFishing);
        await tap(find.byTooltip(l10n.changeLook(l10n.toyFishing)));
        expect(find.byType(BottomSheet), findsOneWidget);
        // The shelf starts to move a frame after the sheet.
        await tester.pump(const Duration(seconds: 1));
        expect(clear(2), greaterThanOrEqualTo(0));
        // With the offer of a locked skin, as for the toys above.
        await tapSkin(l10n.skinGrape);
        expect(find.text(l10n.skinIsPro(l10n.skinGrape)), findsOneWidget);
        expect(clear(2), greaterThanOrEqualTo(offerClear));
        await close();

        // And the fourth toy beside it.
        expectWholeWords(l10n.toyCoins);
        await tap(find.byTooltip(l10n.changeLook(l10n.toyCoins)));
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(clear(3), greaterThanOrEqualTo(0));
        await tapSkin(l10n.skinGrape);
        expect(find.text(l10n.skinIsPro(l10n.skinGrape)), findsOneWidget);
        expect(clear(3), greaterThanOrEqualTo(offerClear));
        await close();
        await tester.ensureVisible(find.byType(ToyCase).first);
        await tester.pump();

        // A borrowed skin tells how long it stays.
        await tap(find.byTooltip(l10n.changeLook(l10n.toyRings)));
        await tapSkin(l10n.skinGrape);
        await tap(find.text(l10n.skinBorrow));
        expect(find.text(l10n.skinHoursLeft(24)), findsOneWidget);
        expect(clear(0), greaterThanOrEqualTo(0));

        // The backdrops, with the longest text below the locked ones.
        await tap(find.text(l10n.tabBackdrops));
        expect(find.text(l10n.backdropReef), findsOneWidget);
        expect(find.text(l10n.starsLeft(16)), findsOneWidget);
        expect(find.text(l10n.daysLeft(5)), findsOneWidget);
        expect(clear(0), greaterThanOrEqualTo(0));

        for (final backdrop in Backdrop.values) {
          expectWholeWords(backdropName(l10n, backdrop));
        }

        await tap(find.text(l10n.tabDecors));
        expect(find.text(l10n.decorPlain), findsOneWidget);
        expect(
          find.text(l10n.roundsLeft(25 - store.progress.roundsDone)),
          findsOneWidget,
        );
        expect(find.text(l10n.starsLeft(32)), findsOneWidget);
        expect(find.text(l10n.daysLeft(10)), findsOneWidget);
        expect(clear(0), greaterThanOrEqualTo(0));
        for (final decor in Decor.values) {
          expectWholeWords(decorName(l10n, decor));
        }
        // The three tabs have their names on one line, in full.
        for (final tab in [l10n.tabSkins, l10n.tabBackdrops, l10n.tabDecors]) {
          final name = tester.renderObject<RenderParagraph>(find.text(tab));
          expect(
            name.size.width,
            greaterThanOrEqualTo(name.getMaxIntrinsicWidth(double.infinity)),
            reason: tab,
          );
        }
        await close();

        // The Pro page: without a network, with a price, then waiting for
        // approval, which is when it holds the most text.
        billing.offline = true;
        await tap(find.text(l10n.shelfPro));
        expect(find.text(l10n.proUnavailable), findsOneWidget);
        billing.offline = false;
        await tap(find.text(l10n.retry));
        await tap(find.text(l10n.proBuy(billing.priceTag!)));
        expect(find.text(l10n.proPending), findsOneWidget);
        expect(find.text(l10n.restorePurchases), findsOneWidget);
        await tap(find.text(l10n.restorePurchases));
        expect(find.text(l10n.proNothingToRestore), findsOneWidget);
        await tap(find.byIcon(Icons.arrow_back));

        await tester.tap(find.byTooltip(l10n.settingsTitle));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(SwitchListTile), findsNWidgets(4));
        expect(find.text(l10n.settingStatistics), findsOneWidget);
        expect(find.text(l10n.settingRemoveAds), findsOneWidget);
        expect(find.text(l10n.restorePurchases), findsOneWidget);
        expect(find.text(l10n.settingPrivacy), findsOneWidget);

        // Every hint stays above the pegs.
        await tester.tap(find.text(l10n.settingTutorial));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final tutorial =
            tester
                    .widget<GameWidget<TankGame>>(
                      find.byType(GameWidget<TankGame>),
                    )
                    .game!
                as TutorialGame;
        final view = tester.getRect(find.byType(GameWidget<TankGame>));
        final pegTop =
            view.top + tutorial.toCanvas(0, freeRings.pegs[1].top).dy;
        Future<void> play(double seconds) async {
          for (var i = 0; i < seconds * 30; i++) {
            await tester.pump(const Duration(milliseconds: 33));
          }
        }

        final left = view.size.bottomLeft(Offset.zero);
        final right = view.size.bottomRight(Offset.zero);
        for (final (hint, text, next) in [
          (
            TutorialHint.hold,
            l10n.tutorialHold,
            () => tutorial.pointerDown(1, left),
          ),
          (TutorialHint.holdDone, l10n.tutorialHoldDone, () {}),
          (
            TutorialHint.release,
            l10n.tutorialRelease,
            () => tutorial.pointerUp(1),
          ),
          (TutorialHint.releaseDone, l10n.tutorialReleaseDone, () {}),
          (
            TutorialHint.stir,
            l10n.tutorialStir,
            () => tutorial.pointerDown(1, left),
          ),
          (
            TutorialHint.counter,
            l10n.tutorialCounter,
            () => tutorial
              ..pointerUp(1)
              ..pointerDown(2, right),
          ),
          (TutorialHint.counterDone, l10n.tutorialCounterDone, () {}),
          (TutorialHint.aim, l10n.tutorialAim, () {}),
        ]) {
          for (var i = 0; tutorial.lesson.hint != hint; i++) {
            expect(i, lessThan(90), reason: 'waiting for $hint');
            await play(0.03);
          }
          await play(0.5);
          expect(
            tester.getBottomLeft(find.text(text)).dy + Space.sm,
            lessThan(pegTop),
            reason: text,
          );
          next();
        }
        tutorial.sim.pieces.first.body.setTransform(
          Vector2(freeRings.pegs[0].x, freeRings.pegs[0].base + 0.5),
          const Rot.identity(),
        );
        await play(3);
        expect(find.text(l10n.tutorialDone), findsOneWidget);
        await tester.tap(find.text(l10n.toShelf));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byTooltip(l10n.settingsTitle));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byTooltip(l10n.backToShelf));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        // The shelf was scrolled down to its cards.
        await tap(find.byIcon(Icons.trip_origin));
        void expectAbovePumps() => expect(
          tester.getBottomLeft(find.byType(ResultCard)).dy,
          lessThan(
            size.height -
                math.max(
                  PumpPanelTokens.minHeight,
                  size.height * PumpPanelTokens.heightFraction,
                ),
          ),
        );
        final game = tester
            .widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>))
            .game!;
        game.sim
          ..time = 1234.5
          ..presses = 1234;
        game.done.value = true;
        await tester.pump(Motion.finale);
        expect(find.text(l10n.newRecord), findsNWidgets(2));
        expect(find.text(l10n.skinOpened(l10n.skinMint)), findsOneWidget);
        expectAbovePumps();
        expect(find.text(l10n.playAgain), findsOneWidget);
        expect(find.byTooltip(l10n.startOver), findsOneWidget);

        // The widest presses that earn a medal, in the play bar and then on
        // the card with the most lines.
        await tap(find.text(l10n.playAgain));
        final most = medalPresses(Toy.rings, Medal.bronze);
        store.progress = store.progress.copyWith(
          roundsDone: skinMilestones[Skin.mint]!.count - 1,
        );
        game.sim
          ..time = 999.9
          ..presses = most;
        await tester.pump();
        expect(find.text('$most / $most'), findsOneWidget);
        final bar = find.ancestor(
          of: find.byType(MedalTally),
          matching: find.byType(FittedBox),
        );
        expect(
          tester
              .getSize(
                find.descendant(of: bar, matching: find.byType(Row)).first,
              )
              .width,
          lessThanOrEqualTo(tester.getSize(bar).width),
        );
        game.done.value = true;
        await tester.pump(Motion.finale);
        expect(find.text(l10n.newRecord), findsNWidgets(2));
        expect(find.text(l10n.skinOpened(l10n.skinMint)), findsOneWidget);
        expect(find.text(l10n.medalBronze), findsOneWidget);
        expectAbovePumps();

        await tap(find.text(l10n.toShelf));
        expect(find.byType(MedalMark), findsOneWidget);
        await tap(find.text(l10n.today).first);
        tester
                .widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>))
                .game!
                .done
                .value =
            true;
        await tester.pump(Motion.finale);
        expect(find.text(l10n.streak(1)), findsOneWidget);
        await tap(find.text(l10n.toShelf));
        expect(find.text(l10n.streak(1)), findsOneWidget);
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
        expectOneRow();

        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.4),
      (const Size(360, 800), 1.4),
    ]) {
      testWidgets('$locale: the challenges and a medal fit '
          '${size.width}x${size.height} at $scale', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1
          // The status bar.
          ..padding = const FakeViewPadding(top: 24);
        tester.platformDispatcher
          ..localesTestValue = [locale]
          ..textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        store.progress = store.progress.copyWith(
          roundsDone: skinMilestones[Skin.mint]!.count - 1,
          sessions: proCardSessions,
          stars: {for (final challenge in challenges) challenge.id: 3},
        );
        final analytics = Analytics(store, FakeAnalytics(), collect: true);
        await tester.pumpWidget(
          PocketWaterToysApp(
            store: store,
            feedback: app.Feedback(store, FakeOutput()),
            purchases: Purchases(store, FakeBilling(), analytics),
            ads: Ads(store, FakeAds(), analytics),
            analytics: analytics,
            share: (_, _) async {},
          ),
        );
        await tester.pump();
        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pump();
          await tester.tap(finder);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        // The two tiers make the shelf scroll on a phone, and its last card
        // can still be reached.
        final shelf = tester.state<ScrollableState>(
          find.ancestor(
            of: find.byType(ToyCase).first,
            matching: find.byType(Scrollable),
          ),
        );
        expect(shelf.position.maxScrollExtent, greaterThan(0));
        await tap(find.text(l10n.shelfPro));
        await tap(find.byIcon(Icons.arrow_back));
        await tap(find.text(l10n.challenges));
        expect(find.text('24 / 24'), findsNWidgets(4));
        // Three in a row.
        double top(String number) =>
            tester.getTopLeft(find.text(number).first).dy;
        expect(top('3'), top('1'));
        expect(top('4'), greaterThan(top('1')));
        for (final rule in [
          l10n.ruleColor,
          l10n.rulePressLimit,
          l10n.ruleBalance,
          l10n.ruleNarrow,
        ]) {
          final name = tester.renderObject<RenderParagraph>(
            find.text(rule, skipOffstage: false).first,
          );
          expect(
            name.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(name.size.width),
            reason: 'a word of "$rule" is broken',
          );
        }

        // The longest text of each rule, then the fullest result card.
        for (final (id, decors) in [
          ('rings.1', false),
          ('rings.5', false),
          ('rings.6', false),
          ('hoops.8', false),
          ('fishing.2', false),
          ('coins.2', false),
          ('coins.3', false),
          ('coins.6', false),
          ('rings.6', true),
        ]) {
          final challenge = challenges.singleWhere((c) => c.id == id);
          final [toy, number] = id.split('.');
          await tap(find.text(number).at(Toy.values.byName(toy).index));
          expect(find.text(ruleText(l10n, challenge)), findsOneWidget);
          final game = tester
              .widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>))
              .game!;
          game.sim
            ..time = 1234.5
            ..presses = challenge.goal;
          await tester.pump();
          expect(
            find.text('${challenge.goal} / ${challenge.goal}'),
            findsOneWidget,
          );
          // The widest numbers fit without being shrunk.
          final most = challenge.tank.pressLimit ?? challenge.goal;
          game.sim.presses = most;
          await tester.pump();
          expect(find.text('$most / $most'), findsOneWidget);
          final bar = find.ancestor(
            of: find.byType(StarTally),
            matching: find.byType(FittedBox),
          );
          expect(
            tester
                .getSize(
                  find.descendant(of: bar, matching: find.byType(Row)).first,
                )
                .width,
            lessThanOrEqualTo(tester.getSize(bar).width),
          );
          store.progress = store.progress.copyWith(
            roundsDone: (decors ? 25 : skinMilestones[Skin.mint]!.count) - 1,
            // One star short of the pond, or two of the starry night.
            stars: {
              for (final other
                  in challenges.where((c) => c.id != id).take(decors ? 10 : 5))
                other.id: 3,
            },
          );
          game.done.value = true;
          await tester.pump(Motion.finale);
          for (final opened in [
            if (decors) ...[
              l10n.decorOpened(l10n.decorDots),
              l10n.decorOpened(l10n.decorStars),
            ] else ...[
              l10n.skinOpened(l10n.skinMint),
              l10n.backdropOpened(l10n.backdropPond),
            ],
          ]) {
            expect(find.text(opened), findsOneWidget);
          }
          final pumps = math.max(
            PumpPanelTokens.minHeight,
            tester.getSize(find.byType(GameWidget<TankGame>)).height *
                PumpPanelTokens.heightFraction,
          );
          // As for the other modes, not measured for large text on the small
          // screen.
          if (scale == 1 || size.height == 800) {
            expect(
              tester.getBottomLeft(find.byType(ResultCard)).dy,
              lessThan(size.height - pumps),
              reason: id,
            );
          }
          await tap(find.text(l10n.toChallenges).last);
          expect(find.byType(ChallengesScreen), findsOneWidget);
        }

        // The medal of free play, with two records and a skin.
        store
          ..records = store.records.copyWith(
            bestSeconds: {'rings.free': 9999},
            bestPresses: {'rings.free': 9999},
          )
          ..progress = store.progress.copyWith(
            roundsDone: skinMilestones[Skin.mint]!.count - 1,
          );
        await tap(find.byIcon(Icons.arrow_back));
        await tap(find.byIcon(Icons.trip_origin));
        final game = tester
            .widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>))
            .game!;
        game.sim
          ..time = 999.9
          ..presses = medalPresses(Toy.rings, Medal.bronze);
        game.done.value = true;
        await tester.pump(Motion.finale);
        expect(find.text(l10n.medalBronze), findsOneWidget);
        expect(find.text(l10n.newRecord), findsNWidgets(2));
        expect(find.text(l10n.skinOpened(l10n.skinMint)), findsOneWidget);
        await tap(find.text(l10n.toShelf));
        expect(find.byType(MedalMark), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.4),
      (const Size(360, 640), 2.0),
      (const Size(360, 800), 1.4),
    ]) {
      testWidgets('$locale: the daily tanks fit '
          '${size.width}x${size.height} at $scale', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 24);
        tester.platformDispatcher
          ..localesTestValue = [locale]
          ..textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        // A day with each rule of each toy.
        for (final (toy, day, rule) in [
          (Toy.rings, 10, Rule.color),
          (Toy.rings, 11, Rule.pressLimit),
          (Toy.rings, 13, Rule.balance),
          (Toy.hoops, 10, Rule.color),
          (Toy.hoops, 11, Rule.pressLimit),
          (Toy.hoops, 13, Rule.narrow),
          (Toy.fishing, 12, Rule.color),
          (Toy.fishing, 10, Rule.pressLimit),
          (Toy.coins, 14, Rule.color),
          (Toy.coins, 15, Rule.pressLimit),
          (Toy.coins, 10, Rule.balance),
        ]) {
          final ruled = dailyTank(toy, 20270100 + day);
          expect(ruled.rule, rule);
          // The round opens a skin, and its streak a backdrop.
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.withData({
                'progress': jsonEncode({
                  'v': 1,
                  'tutorialSeen': true,
                  'roundsDone': skinMilestones[Skin.mint]!.count - 1,
                }),
                'daily': jsonEncode({
                  'v': 1,
                  'done': {
                    'rings': [
                      for (var before = 4; before > 0; before--)
                        20270100 + day - before,
                    ],
                  },
                }),
              });
          final store = await Store.load();
          final analytics = Analytics(store, FakeAnalytics(), collect: true);
          await tester.pumpWidget(
            PocketWaterToysApp(
              store: store,
              feedback: app.Feedback(store, FakeOutput()),
              purchases: Purchases(store, FakeBilling(), analytics),
              ads: Ads(store, FakeAds(), analytics),
              analytics: analytics,
              share: (_, _) async {},
              clock: () => DateTime(2027, 1, day, 12),
            ),
          );
          await tester.pump();
          Future<void> tap(Finder finder) async {
            await tester.ensureVisible(finder);
            await tester.pump();
            await tester.tap(finder);
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
          }

          await tap(find.text(l10n.today).at(toy.index));
          expect(find.text(ruleText(l10n, ruled)), findsOneWidget);
          final game = tester
              .widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>))
              .game!;
          game.sim
            ..time = 1234.5
            ..presses = ruled.tank.pressLimit ?? ruled.goal;
          await tester.pump();
          final bar = find.ancestor(
            of: find.byType(StarTally),
            matching: find.byType(FittedBox),
          );
          if (scale < 2) {
            expect(
              tester
                  .getSize(
                    find.descendant(of: bar, matching: find.byType(Row)).first,
                  )
                  .width,
              lessThanOrEqualTo(tester.getSize(bar).width),
            );
          }
          game.done.value = true;
          await tester.pump(Motion.finale);
          expect(find.text(l10n.streak(5)), findsOneWidget);
          expect(
            find.text(l10n.stickerOpened(l10n.stickerName('crab'))),
            findsOneWidget,
          );
          expect(
            find.text(l10n.backdropOpened(l10n.backdropSunset)),
            findsOneWidget,
          );
          final pumps = math.max(
            PumpPanelTokens.minHeight,
            tester.getSize(find.byType(GameWidget<TankGame>)).height *
                PumpPanelTokens.heightFraction,
          );
          final card = tester.getBottomLeft(find.byType(ResultCard)).dy;
          if (scale == 1 || size.height == 800) {
            expect(card, lessThan(size.height - pumps), reason: '$toy $rule');
          }
          // Very large text scrolls, and the buttons stay in view.
          expect(card, lessThanOrEqualTo(size.height));
          await tester.tap(find.text(l10n.toShelf).last);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(PlayScreen), findsNothing);
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.4, 2.0]) {
      testWidgets('$locale: the album fits 360x640 at $scale', (tester) async {
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 24);
        tester.platformDispatcher
          ..localesTestValue = [locale]
          ..textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        // All of them, then none.
        for (final days in [Sticker.values.length, 0]) {
          SharedPreferencesAsyncPlatform
              .instance = InMemorySharedPreferencesAsync.withData({
            'daily': jsonEncode({
              'v': 1,
              'done': {
                'rings': [for (var day = 1; day <= days; day++) 20270100 + day],
              },
            }),
          });
          final store = await Store.load();
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: AlbumScreen(
                store: store,
                feedback: app.Feedback(store, FakeOutput()),
              ),
            ),
          );
          await tester.pump();
          final title = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(l10n.album),
            ),
          );
          if (scale == 1) expect(title.didExceedMaxLines, isFalse);
          for (final sticker in Sticker.values) {
            final text = days > 0
                ? l10n.stickerName(sticker.name)
                : l10n.stickerLocked(sticker.index + 1);
            final name = tester.renderObject<RenderParagraph>(find.text(text));
            // No word is broken, up to the 40% that text has to survive.
            if (scale > 1.4) continue;
            expect(
              name.getMinIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(name.constraints.maxWidth),
              reason: text,
            );
          }
        }
      });
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.4, 2.0]) {
      testWidgets('$locale: Tank Lab fits 360x640 at $scale', (tester) async {
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 24);
        tester.platformDispatcher
          ..localesTestValue = [locale]
          ..textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        final billing = FakeBilling()..owned = Ownership.owned;
        final analytics = Analytics(store, FakeAnalytics(), collect: true);
        await tester.pumpWidget(
          PocketWaterToysApp(
            store: store,
            feedback: app.Feedback(store, FakeOutput()),
            purchases: Purchases(store, billing, analytics),
            ads: Ads(store, FakeAds(), analytics),
            analytics: analytics,
            share: (_, _) async {},
          ),
        );
        await tester.pump();
        await tester.pump();
        addTearDown(() => store.pro = false);
        Future<void> tap(Finder finder) async {
          if (scale > 1.4) await tester.ensureVisible(finder);
          await tester.pump();
          await tester.tap(finder);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        for (final (toy, words) in [
          (l10n.toyRings, [l10n.labRings, l10n.labPegs]),
          (l10n.toyHoops, [l10n.labBalls, l10n.labHoops]),
          (l10n.toyFishing, [l10n.labFish, l10n.labHooks]),
          (l10n.toyCoins, [l10n.labCoins, l10n.labBanks]),
        ]) {
          // The shelf scrolls to its second tier.
          await tester.ensureVisible(find.byTooltip(l10n.tankLabOf(toy)));
          await tap(find.byTooltip(l10n.tankLabOf(toy)));
          expect(find.byType(LabScreen), findsOneWidget);
          // The waters are on one line. What is counted may take two, but no
          // word of it breaks.
          for (final (word, whole) in [
            (l10n.labThin, true),
            (l10n.labNormal, true),
            (l10n.labThick, true),
            for (final word in words) (word, false),
          ]) {
            final text = tester.renderObject<RenderParagraph>(find.text(word));
            expect(
              text.constraints.maxWidth,
              greaterThanOrEqualTo(
                whole
                    ? text.getMaxIntrinsicWidth(double.infinity)
                    : text.getMinIntrinsicWidth(double.infinity),
              ),
              reason: word,
            );
          }
          // In view without scrolling, up to text 1.4 times as large.
          if (scale > 1.4) {
            await tester.scrollUntilVisible(find.text(l10n.tutorialPlay), 50);
          }
          await tap(find.text(l10n.tutorialPlay));
          tester
                  .widget<GameWidget<TankGame>>(
                    find.byType(GameWidget<TankGame>),
                  )
                  .game!
                  .done
                  .value =
              true;
          await tester.pump(Motion.finale);
          await tap(find.text(l10n.backToLab));
          await tap(find.byTooltip(l10n.backToShelf));
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.4, 2.0]) {
      testWidgets('$locale: the past tanks fit 360x640 at $scale', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 24);
        tester.platformDispatcher
          ..localesTestValue = [locale]
          ..textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final l10n = lookupAppLocalizations(locale);
        final analytics = Analytics(store, FakeAnalytics(), collect: true);
        await tester.pumpWidget(
          PocketWaterToysApp(
            store: store,
            feedback: app.Feedback(store, FakeOutput()),
            purchases: Purchases(store, FakeBilling(), analytics),
            ads: Ads(store, FakeAds(), analytics),
            analytics: analytics,
            share: (_, _) async {},
            // The last month with six rows of weeks.
            clock: () => DateTime(2027, 5, 31),
          ),
        );
        await tester.pump();
        addTearDown(() => store.pro = false);
        Future<void> tap(Finder finder) async {
          if (scale > 1) await tester.ensureVisible(finder);
          await tester.pump();
          await tester.tap(finder);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }

        // The most stars, on the picked day.
        store.daily = store.daily.withStars({
          for (final toy in Toy.values)
            Daily.keyOf(toy.name, 20270530): RuledTank.maxStars,
        });
        await tap(find.byTooltip(l10n.archive));
        final stars = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.text('★12'),
            matching: find.byType(RichText),
          ),
        );
        expect(stars.size.width, stars.getMaxIntrinsicWidth(double.infinity));
        final title = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(l10n.archive),
          ),
        );
        if (scale == 1) expect(title.didExceedMaxLines, isFalse);
        // At the normal text size two toys are in view without scrolling.
        await tap(find.widgetWithText(FilledButton, l10n.toyHoops));
        expect(find.byType(ProScreen), findsOneWidget);
        await tap(find.byIcon(Icons.arrow_back));

        store.pro = true;
        await tester.pump();
        await tap(find.widgetWithText(FilledButton, l10n.toyHoops));
        tester
                .widget<GameWidget<TankGame>>(find.byType(GameWidget<TankGame>))
                .game!
                .done
                .value =
            true;
        await tester.pump(Motion.finale);
        await tap(find.text(l10n.backToArchive));
        expect(find.byType(ArchiveScreen), findsOneWidget);

        // An unfinished round of another day, on all toys.
        for (final toy in Toy.values) {
          final button = find.widgetWithText(FilledButton, toyName(l10n, toy));
          await tester.ensureVisible(button);
          await tap(button);
          tester
                  .widget<GameWidget<TankGame>>(
                    find.byType(GameWidget<TankGame>),
                  )
                  .game!
                  .sim
                  .presses =
              4;
          await tap(find.byTooltip(l10n.backToArchive));
        }
        await tester.ensureVisible(find.text('3'));
        await tap(find.text('3'));
        expect(
          find.text(
            l10n.archiveReplaces(
              MaterialLocalizations.of(
                tester.element(find.byType(ArchiveScreen)),
              ).formatShortDate(DateTime(2027, 5, 30)),
            ),
          ),
          findsNWidgets(4),
        );
        await tap(find.widgetWithText(FilledButton, l10n.toyHoops));
        expect(find.byType(PlayScreen), findsOneWidget);
        await tap(find.byTooltip(l10n.backToArchive));
        for (final toy in Toy.values) {
          store.rounds = store.rounds.put(Mode.archive.keyOf(toy), null);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final scale in [1.0, 1.4]) {
      testWidgets('$locale: the hint of Coin Drop fits 360x640 at $scale', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1
          ..padding = const FakeViewPadding(top: 24);
        tester.platformDispatcher
          ..localesTestValue = [locale]
          ..textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final analytics = Analytics(store, FakeAnalytics(), collect: true);
        await tester.pumpWidget(
          PocketWaterToysApp(
            store: store,
            feedback: app.Feedback(store, FakeOutput()),
            purchases: Purchases(store, FakeBilling(), analytics),
            ads: Ads(store, FakeAds(), analytics),
            analytics: analytics,
            share: (_, _) async {},
          ),
        );
        await tester.pump();
        final coins = find.byType(ToyCase).at(Toy.coins.index);
        await tester.ensureVisible(coins);
        await tester.pump();
        await tester.tap(coins);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        final l10n = lookupAppLocalizations(locale);
        expect(find.text(l10n.coinHint), findsOneWidget);
        final tank = find.byType(GameWidget<TankGame>);
        final game = tester.widget<GameWidget<TankGame>>(tank).game!;
        final slot = game.config.banks
            .map((b) => game.toCanvas(b.x, b.y).dy)
            .reduce(math.min);
        final card = tester.getRect(
          find
              .ancestor(
                of: find.text(l10n.coinHint),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final below = card.bottom - tester.getTopLeft(tank).dy;
        // The slot that it speaks of stays in view, but for large text.
        if (scale == 1) expect(below, lessThan(slot));
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('an unsupported system language falls back to English', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = [const Locale('it')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final analytics = Analytics(store, FakeAnalytics(), collect: true);
    await tester.pumpWidget(
      PocketWaterToysApp(
        store: store,
        feedback: app.Feedback(store, FakeOutput()),
        purchases: Purchases(store, FakeBilling(), analytics),
        ads: Ads(store, FakeAds(), analytics),
        analytics: analytics,
        share: (_, _) async {},
      ),
    );
    await tester.pump();
    expect(find.text('Pick up a toy'), findsOneWidget);
  });

  test('decimals and plurals follow the language', () {
    String stats(String code, int presses) =>
        lookupAppLocalizations(Locale(code)).resultStats(12.34, presses);
    expect(stats('en', 1), '12.3 s · 1 pump');
    expect(stats('es', 2), '12,3 s · 2 bombeos');
    expect(stats('vi', 1), '12,3 giây · 1 lần bơm');
  });
}
