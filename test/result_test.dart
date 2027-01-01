import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketwatertoys/app/medals.dart';
import 'package:pocketwatertoys/app/result.dart';
import 'package:pocketwatertoys/game/challenges.dart';
import 'package:pocketwatertoys/game/medals.dart';
import 'package:pocketwatertoys/game/tank_config.dart';
import 'package:pocketwatertoys/l10n/app_localizations.dart';
import 'package:pocketwatertoys/l10n/app_localizations_en.dart';
import 'package:pocketwatertoys/services/store.dart';
import 'package:pocketwatertoys/theme/decors.dart';
import 'package:pocketwatertoys/theme/skins.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late Records records;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    records = (await Store.load()).records;
  });

  RoundResult finish(double seconds, int presses, [String key = 'rings.free']) {
    final (updated, result) = compareWithRecords(
      records,
      key,
      seconds: seconds,
      presses: presses,
    );
    records = updated;
    return result;
  }

  test('the first round sets both records without a new-record label', () {
    final result = finish(42.34, 31);
    expect(result.bestSeconds, 42.3);
    expect(result.bestPresses, 31);
    expect(result.newBestSeconds, isFalse);
    expect(result.newBestPresses, isFalse);
    expect(records.bestSeconds, {'rings.free': 42.3});
    expect(records.bestPresses, {'rings.free': 31});
  });

  for (final (name, seconds, presses, best, isNew) in [
    ('faster only', 40.0, 35, (40.0, 31), (true, false)),
    ('fewer presses only', 50.0, 20, (42.3, 20), (false, true)),
    ('better at both', 40.0, 20, (40.0, 20), (true, true)),
    ('worse at both', 50.0, 35, (42.3, 31), (false, false)),
    ('equal', 42.3, 31, (42.3, 31), (false, false)),
    ('faster by less than is shown', 42.26, 31, (42.3, 31), (false, false)),
  ]) {
    test('a round $name', () {
      finish(42.34, 31);
      final result = finish(seconds, presses);
      expect((result.bestSeconds, result.bestPresses), best);
      expect((result.newBestSeconds, result.newBestPresses), isNew);
      expect(records.bestSeconds['rings.free'], best.$1);
      expect(records.bestPresses['rings.free'], best.$2);
    });
  }

  test('each toy has its own records', () {
    finish(42.3, 31);
    final result = finish(90, 60, 'hoops.free');
    expect(result.newBestSeconds, isFalse);
    expect(records.bestSeconds, {'rings.free': 42.3, 'hoops.free': 90});
    expect(records.bestPresses, {'rings.free': 31, 'hoops.free': 60});
  });

  group('the result card', () {
    final l10n = AppLocalizationsEn();

    Future<void> show(
      WidgetTester tester, {
      bool reduceMotion = false,
      (Challenge, int)? challenge,
    }) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Material(
          child: Center(
            child: ResultCard(
              (
                seconds: 40,
                presses: 20,
                bestSeconds: 40,
                bestPresses: 20,
                newBestSeconds: true,
                newBestPresses: false,
              ),
              mode: challenge == null ? Mode.free : Mode.challenge,
              challenge: challenge,
              medal: challenge == null ? Medal.silver : null,
              opened: const {Skin.mint, Decor.dots},
              reduceMotion: reduceMotion,
              onShare: (_) {},
              onAgain: () {},
              onLeave: () {},
            ),
          ),
        ),
      ),
    );

    /// How much of [finder] can be seen, from 0 to 1.
    double seen(WidgetTester tester, Finder finder) => tester
        .widgetList<Opacity>(
          find.ancestor(of: finder, matching: find.byType(Opacity)),
        )
        .fold(1, (all, fade) => all * fade.opacity);

    double sizeOf(WidgetTester tester, Finder finder) =>
        tester.getRect(finder).width / tester.getSize(finder).width;

    /// What [look] sees of each of [finders] in every frame of two seconds.
    Future<List<List<double>>> watch(
      WidgetTester tester,
      List<Finder> finders,
      double Function(WidgetTester tester, Finder finder) look,
    ) async {
      final frames = <List<double>>[];
      for (var i = 0; i < 120; i++) {
        frames.add([for (final finder in finders) look(tester, finder)]);
        await tester.pump(const Duration(microseconds: 16667));
      }
      return frames;
    }

    final opened = [
      find.text(l10n.skinOpened(l10n.skinMint)),
      find.text(l10n.decorOpened(l10n.decorDots)),
    ];
    final lines = {
      'free play': (
        null,
        [
          find.text(l10n.resultStats(40, 20)),
          find.text(l10n.medalSilver),
          find.text(l10n.resultBestSeconds(40)),
          find.text(l10n.resultBestPresses(20)),
          ...opened,
        ],
      ),
      'a challenge': (
        (challenges.first, 2),
        [
          find.text(l10n.resultStats(40, 20)),
          find.text(l10n.starForFinish),
          find.byIcon(Icons.star).at(1),
          find.text(l10n.starForGoal(challenges.first.goal)),
          ...opened,
        ],
      ),
    };
    for (final MapEntry(key: name, value: (challenge, finders))
        in lines.entries) {
      for (final reduceMotion in [false, true]) {
        testWidgets('its lines come one after another after $name '
            '(reduced motion: $reduceMotion)', (tester) async {
          await show(tester, challenge: challenge, reduceMotion: reduceMotion);
          final frames = await watch(tester, finders, seen);
          expect(frames.first, everyElement(0));
          expect(frames.last, everyElement(1));
          final starts = [
            for (var i = 0; i < finders.length; i++)
              frames.indexWhere((frame) => frame[i] > 0),
          ];
          for (var i = 1; i < starts.length; i++) {
            expect(starts[i], greaterThan(starts[i - 1] + 3));
          }
        });
      }
    }

    testWidgets('a new record, the medal and the stars of the round pop', (
      tester,
    ) async {
      Future<List<double>> sizes(Finder finder) async => [
        for (final frame in await watch(tester, [finder], sizeOf)) frame.single,
      ];
      final badge = find.text(l10n.newRecord);
      final star = find.byIcon(Icons.star).last;
      final missed = find.byIcon(Icons.star_border);
      for (final (finder, challenge, pops) in [
        (badge, null, true),
        (find.byType(MedalMark), null, true),
        (star, (challenges.first, 2), true),
        (missed, (challenges.first, 2), false),
      ]) {
        await show(tester, challenge: challenge);
        final seen = await sizes(finder);
        expect(seen.first, pops ? 0 : 1);
        expect(
          seen.reduce((a, b) => a > b ? a : b),
          pops ? greaterThan(1.05) : 1,
        );
        expect(seen.last, 1);
        await tester.pumpWidget(const SizedBox());

        await show(tester, challenge: challenge, reduceMotion: true);
        expect(await sizes(finder), everyElement(1));
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('can be used and read out before its lines have come', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      // The card itself has to be there.
      await tester.pump(const Duration(milliseconds: 16));
      expect(seen(tester, opened.last), 0);
      expect(find.semantics.byLabel(l10n.skinOpened(l10n.skinMint)), findsOne);
      expect(find.text(l10n.playAgain).hitTestable(), findsOneWidget);
      semantics.dispose();
    });
  });
}
