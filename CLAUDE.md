# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Pocket Water Toys is a Flutter game for Android and iOS: a shelf of 90s-style handheld water toys (pump water, land rings on pegs and balls in hoops, bring fish to hooks). Solo developer, built with Claude Code on a Mac Mini. Reply to the owner in Vietnamese.

Status: Phase 1 (internal MVP) is in progress, on top of the Phase 0 prototype. The current phase and what is left are in `docs/product-spec.md` section 7 — update that table when a phase item is finished.

## Rules

- Communicate with the user in Vietnamese. Use another language only when the user requests it.
- All generated documents must be saved in the docs/ folder. If you need to save them elsewhere, ask the user before saving; for example, ask for or suggest a location to save files that are not Markdown (.md) files.
- Keep the privacy policy and the terms of use in `docs/legal/` true. A change that affects them (a new SDK or permission, data stored or sent, ads, the consent flow, the full version, age, contact or website) updates both the `en.md` and `vi.md` files in the same PR.
- Create or edit images only with the `flux3-image` skill (FLUX 3 Image Klein, a local model installed on this Mac), with a detailed prompt written in English. Do not use Asset House. Record what was made and how in `docs/asset-licenses.md`.
- Limit comments in the code. Only include comments when necessary to explain something the code does not make clear on its own.
- Once an issue is completed, record it in `docs/deploy_note.md` on the same branch where the issue was worked on, and commit it along with the code:
  - The version number is the **next** version of `version:` in `pubspec.yaml`, always calculated using the `patch` method as in `build-release.ps1`: build +1; patch +1, but if patch is currently 9, reset it to 0 and increment the minor version by 1; if the minor version is also 9, reset it to 0 and increment the major version by 1. For example, `1.2.4+25` → `## 1.2.5+26`, `1.2.9+30` → `## 1.3.0+31`.
  - If the version in `pubspec.yaml` hasn’t been incremented yet, add the new version to the existing entry; if it has been incremented, create a new entry at the top. Keep the old entries as-is.
  - One line per issue: `* Issues #111: <a sentence in Vietnamese describing what the user sees that has changed>`; when working on that issue, edit the existing line. If there is no issue, write `* Fix: <description>`. Changes not visible to the user (refactoring, tests, documentation) should not be recorded.

## Commands

```
flutter analyze
dart format lib test tool
flutter gen-l10n                                          # after editing lib/l10n/*.arb; the output is gitignored
dart run tool/make_sounds.dart                            # after editing it; commit the files in assets/sounds
flutter test tool/make_images.dart                        # after changing art/ or a size of a net (macOS); commit assets/images and the icons
flutter test tool/make_challenge_lines.dart               # after changing a challenge or a feel constant; commit test/challenge_lines.json
flutter test                                              # compiles Box2D and SoLoud for the host; one run at a time
flutter test test/sim_test.dart --plain-name "a ring standing on edge beside a peg does not score"
flutter test test/sim_test.dart --plain-name "daily tanks" --dart-define=DAILY_DAYS=3653   # ten years of daily tanks, about 7 minutes; after changing the daily draw, TankConfig.valid or a feel constant
flutter build ios --simulator --debug
flutter build apk --debug
flutter run --release                                     # real phone only; the only valid H6 number
node website/tools/build.mjs                              # after editing docs/legal, website/src or website/content; commit the output
```

## Architecture (current prototype)

- `lib/game/tank_config.dart`: `TankConfig` is one tank: its toy, where the targets are and the colour of each piece. `TankConfig.free(toy)` is the tank of free play. `Toy.fishing` (Go Fishing) and `Toy.coins` (Coin Drop) have free play alone, which `Toy.freeOnly` says: no daily tank, no challenge, no Tank Lab and no past tank, so `dailyConfig` and `labTank` throw for them. The targets of Go Fishing are `Lure`s, the hooks; the name keeps them apart from `Hoop`. A tank of it is `valid` only with the lures of free play. The targets of Coin Drop are `Bank`s, piggy banks with the slot at the ridge of the roof, and a tank of it is `valid` only with the banks of free play. The sizes of the tank and of its targets (floor, nozzles, rim, net) are top-level there and shared with the renderer, so change them in one place. It imports no forge2d, so code that only needs a `TankConfig` is tested without `initializeForge2D()`. `TankConfig.valid` says whether a round on a tank can always be finished, and without breaking a rule; its limits are measurements, counted in tenths of a metre (`docs/system-design.md` section 4.2). A rule is an optional field (`color` of a `Peg` or a `Hoop`, `pressLimit`, `balance`, `narrow`), and a tank can have several. `narrow` gives every hoop the rim `narrowHoopHalf` and is the one rule that changes the physics. `waterDrag` is how thick the water is; only Tank Lab sets it. `toJson` writes a rule only when the tank has it, and the drag only when it is not `normalDrag`, so other tanks keep their JSON.
- `lib/game/daily.dart`: `dayKey` is the day on the player's own clock, and `dailyConfig(toy, day)` is the tank of that day, the same on every phone. It draws with its own xorshift32 and keeps a draw only if it is `valid`.
- `lib/game/challenges.dart`: `challenges`, the 16 challenges: each has an `id` (the key of its stars in storage, so from 1.0 on it never changes), a tank with one main rule (a narrow rim comes with a press limit), and a `goal`, the most presses for the third star. `Challenge.stars` is the only star rule, also during a round; `pressTarget` follows it and gives the presses the play bar counts up to. `rule` names the main rule, and `key` (`challenge.<id>`) names the unfinished round in storage.
- `lib/game/lab.dart`: `labTank` builds a tank of Tank Lab from a `LabSetup` (the water, how many pieces, how many targets); the places of the targets are fixed for each number of them. `fitLab` asks `TankConfig.valid`, the only rule: it takes pieces away until they fit, or returns null. The names of `LabWater` are storage keys.
- `lib/game/tank_sim.dart`: `TankSim` owns the Box2D world, pumps, water field and scoring of one `TankConfig`. World units are metres with y up. `save()` keeps the tank's JSON in the round, and a saved round is taken back only on a tank with equal JSON: the sim never builds a tank from stored data. Rules only judge: `broken` turns true when a round breaks one and stays so, the round plays on to `done`, and `save()` keeps the flag. `holdOn(target)` is how much of its time a piece has been in place on a target, and `onNearMiss` tells of one that leaves after half of it; both only look on, and targets are numbered as in the `TankConfig`. A lure is no body. A fish scores when its mouth stays at a free lure; then it leaves the physics (`isEnabled = false`) and the sim moves it to its own place below the lid, so nothing in that tank can hold a fish back. A bank is a solid body and its slot is no gap. A coin scores when it stands on edge with its lower tip at a slot; then it leaves the physics too and the sim lays it on the coins already in that bank (`Piece.bank`). `save()` writes a coin on its way down where it will lie, so a restored round reads the bank of a coin from its x.
- `lib/game/tank_game.dart`: `TankGame` (Flame) owns a `TankSim`, draws it (`_pt` flips y into screen space), maps pointers to pumps, publishes `scored`, `done` and `tally` (the presses and `broken`, in one value), and reports presses, empty pumps, hits, landings and frames through callbacks. A piece scores while it still falls; the count, the sound and the result wait until it lands. So do the effects, which only this class knows: the piece pops, bubbles burst out, and after the last piece they fill the tank while the play screen holds the result card back for `Motion.finale`. A light behind a target grows with `sim.holdOn`, and a near miss shakes the target. `renderToy`, which draws the shared picture, leaves all of these out. A target for one piece colour is drawn in that colour, with a badge of its symbol below it. Restart disposes the sim and creates a new one; so does restoring a saved round (`TankSim.save()` and the `saved` argument). Undoing a restart restores such a round, which the play screen keeps in memory for 5 seconds.
- `lib/app/settings.dart`: the settings page, opened by the gear on the shelf. The H1 and H6 numbers are at its end.
- `lib/app/challenges.dart`: the page with the 16 challenges (route `/challenges`, opened by the card on the shelf), and what the play screen shows only in a challenge: `RuleCard` until the first press, `ChallengeTally` in the play bar. `earnStars` keeps the most stars of each challenge; they only grow.
- `lib/app/tank_lab.dart`: the Tank Lab page of a toy (route `/rings.lab`), only for an owner of Pro, and `LabButton`, the way in on each toy of the shelf, which leads to the Pro page without Pro. `labSetupOf` reads what was set from `settings.lab` and falls back to the free tank. A round is `PlayScreen(toy, Mode.lab)` at `/rings.lab/play`, so the page is below it, also when the app opens on it; it has no records.
- `lib/app/archive.dart`: the page with the daily tanks of days gone by (route `/archive`, opened by the calendar button on the shelf). Everyone can look; only an owner of Pro can play. A round is `PlayScreen(toy, Mode.archive, pastDay: day)` at `/archive/rings.20270203`, a route that `onGenerateRoute` reads with `parsePastRoute`. It never writes `store.daily`, so it cannot mend a streak, and it has no records and no ads.
- `lib/app/pro.dart`: the Pro page (route `/pro`), opened from the settings, a locked Pro skin, the card on the shelf and, without Pro, the Tank Lab button of a toy and the page with the past tanks; Back returns to whichever opened it. Also `showNotice` (the short message) and `restorePurchases`, shared with the settings.
- `lib/app/daily.dart`: `streakOn`, the days in a row on which a daily tank was finished, over both toys, and `longestStreak`, the most there ever were. `streakOn` takes the day as an argument.
- `lib/app/result.dart`: the result card, the `DoneCard` it shares with the tutorial, `openLooks`, what milestones have opened so far, and `compareWithRecords`, which compares a finished round with the records. The play screen stores what it returns only for free play: the other modes have no records. After a challenge the card has a line for each star instead. Its lines fade in one after another (`Motion.line`), but all have their place and are read out from the start.
- `lib/app/share.dart`: the picture of a finished round: `shareLines` is what it says in each mode, `drawShareImage` draws it off the screen with `TankGame.renderToy`, over the print of the decor. The app hands it to a `ShareImage`: `sharePng` (`lib/services/phone_share.dart`, the only file that imports `share_plus`) in the app, a function of the test in tests.
- `lib/app/skins.dart`: which skin a toy wears (`skinOf`), which ones may be used, the 24-hour loan (`borrowSkin`), and the sheet that changes the skin, the backdrop or the decor and offers a loan for a rewarded ad. The rules take the time as an argument. A play screen decides on its skin once, when it opens.
- `lib/app/milestones.dart`: `Milestone` opens something for good at a number of finished rounds, of stars, or of days in the longest streak. Nothing is stored about it, as those only grow, so from 1.0 on its number never goes up and no challenge is removed. Used by the backdrops, the decors and the skin `mint`.
- `lib/app/backdrops.dart`: what opens each `Backdrop` (`lib/theme/backdrops.dart`), which one a toy has (`backdropOf`), and the tab with them on the sheet of the skins. A backdrop is only a picture behind the water; `TankView` loads it and hands it to `TankGame.backdrop`. A new one has to pass the contrast test in `test/game_test.dart`, so it is always light.
- `lib/theme/toy_art.dart`: the pictures of the pieces and targets of each toy, and where each is in them, and of the floor that all tanks share (cut to `floorLine` with rounded corners, `TankTokens.floorRound`, in code). `TankView` hands the one of its toy to `TankGame.art`; without it the game draws them in code. A piece is grey there and takes its own colour. So do a peg and the rim of a hoop for one colour.
- `lib/theme/skin_prints.dart`: the two shapes that each skin prints on its case while the decor is `plain`; another decor replaces them. `TankGame._paintMould` draws the relief of the case (the frame of the tank, the plate and the wells of the pumps), also for the shared picture. Beside the pumps it is only lighter than the plastic.
- `lib/app/decors.dart`: what opens each `Decor` (`lib/theme/decors.dart`), which one a toy has (`decorOf`), and the tab with them on the sheet of the skins. A decor goes with every skin. `lib/theme/decors.dart` draws the prints on the case and the pumps, always lighter than the plastic; `TankGame` draws what is on the pieces, always darker than the piece, and on the targets. A new one has to pass the tests in `test/game_test.dart` and `test/symbols_test.dart`, and its shape on a target must not look like one of the six symbols.
- `lib/app/clay.dart`: the matte clay of the user interface (`docs/design-system.md` section 5.1): `clayDecoration`, `ClayCard`, `clayButton`, `ClayIconButton`, `ClayPanel` and `clayAppBar`. The themes of `FilledButton` and `OutlinedButton` in `lib/main.dart` use it; an `OutlinedButton` also needs `clipBehavior: Clip.none`, or its shadow is cut off. The toys, the tank and the pumps are glossy plastic, never clay.
- `lib/app/skin_case.dart`: the small toy case of the shelf, of the sheet and of the Pro page.
- `lib/app/sheet_choice.dart`: one skin, backdrop or decor on that sheet, with its mark and what is missing; `MilestoneChoices` is the row of the backdrops and of the decors.
- `lib/app/tutorial.dart`: the tutorial with three rings, opened at the first launch and from the settings. It is not a round: only `progress.tutorialSeen` is stored.
- `lib/app/tutorial_game.dart`: `Lesson` watches the sim to choose the hint; `TutorialGame` is the `TankGame` that draws the hand, the air ring, the arrows and the path over the tank.
- `lib/app/tank_view.dart`: `TankView` shows a `TankGame`, forwards raw pointers to it and names its pumps for screen readers, for the play screen and the tutorial. `HintCard` is the card at the top of the tank, for the hints of the tutorial. `StartCard` is one that stays until the first press: the rule of a challenge, and in Coin Drop, until a first round is finished, how a coin gets in.
- `lib/services/store.dart`: `Store` keeps `settings` (with what was set in Tank Lab), `progress` (with the stars, by challenge id), `records`, `rounds` (the unfinished rounds), `daily` (the finished days of each toy), `pro` and `ads` (what the ad rules count) on the device. Assigning one saves it and notifies. Services never import the game, so toys are stored by name, and rounds and records under `Mode.keyOf(toy)`, such as `rings.free`; the round of a challenge goes under `Challenge.key`.
- `lib/services/purchases.dart`: `Purchases` holds every Pro rule and is the only writer of `store.pro`; everything else reads `store.pro`. It asks the store at launch, at each new session and after store events, and follows the three-way rule of `docs/system-design.md` section 6.3. It talks to a `Billing`: `PhoneBilling` (`lib/services/phone_billing.dart`, the plugins) in the app, `test/fake_billing.dart` in tests.
- `lib/services/ads.dart`: `Ads` holds every ad rule and is the only writer of `store.ads`: consent first (UMP), interstitial pacing (`mayShowInterstitial`), the daily loans, the banner of the shelf. Nothing starts before the shelf is first in view, and nothing starts for an owner of Pro. It talks to an `AdSdk`: `PhoneAds` (`lib/services/phone_ads.dart`, the only file that imports `google_mobile_ads`) in the app, `test/fake_ads.dart` in tests. `adRequest()` in `phone_ads.dart` is the only place that builds an ad request.
- `lib/services/analytics.dart`: `Analytics` holds every statistics rule (`docs/system-design.md` section 7): UMP's answer, the switch, the events. Screens, `Ads` and `Purchases` call it; the game does not. It talks to an `AnalyticsSdk`: `PhoneAnalytics` (`lib/services/phone_analytics.dart`, the only file that imports `firebase_analytics`) in the app, `test/fake_analytics.dart` in tests. Debug and profile builds send nothing without `--dart-define=ANALYTICS=true`. The three Firebase config files are gitignored, and a build fails without them.
- `lib/services/feedback.dart`: `Feedback` is the only way to make a sound or a vibration. It holds the rules (settings, silent mode, pump rumble) and plays through a `FeedbackOutput`: `PhoneOutput` (the plugins) in the app, `test/fake_output.dart` in tests.
- `lib/theme/`: `tokens.dart` is the only file with raw colours, font sizes and durations (`test/tokens_test.dart` enforces it); `skins.dart` holds the `Skin` enum, `backdrops.dart` the `Backdrop` enum and `decors.dart` the `Decor` enum, whose names are storage keys.
- `lib/main.dart`: loads the `Store`, then the shelf and play screens. `PlayScreen(toy, mode)` plays free, daily or the tank of Tank Lab, with `challenge` one of the challenges, and with `pastDay` the daily tank of a day gone by; it settles the day when it opens and keeps it over midnight. A challenge has the route `/challenges/<id>`, so the page with the challenges is below it, also when the app opens on it. It saves its round when it closes or the app leaves the foreground, and the app opens on a round it was closed in, unless that was a round of `Mode.daily` on an earlier day, or one of `Mode.lab` or `Mode.archive` and Pro is gone. `Sessions` counts `progress.sessions` (a launch, or a return after 30 minutes away) and tells `Ads` when one starts; the shelf has as many toys on a tier as the screen is wide, two on a phone, so the third and the fourth toy stand on a second tier and the shelf scrolls up and down; opening the sheet of a toy on a lower tier scrolls that toy to the top, clear of the sheet, and closing it scrolls back; the shelf shows the card of the challenges from the first launch and the Pro card from session 3. `ShelfWatch` tells `Ads` whether the shelf is in view (a sheet does not cover it), and `AdSlot` is the banner slot at the bottom of the shelf. The play screen asks for an interstitial when it is left while the result card shows. The static `Session` is something else: it collects the H1 and H6 numbers.
- `website/`: the static site with the privacy policy and the terms, built from `docs/legal/`. See `docs/system-design.md` section 12.1.
- `initializeForge2D()` must complete before any `TankSim` exists (tests call it in `setUpAll`). The world is native memory, so always `dispose()` a sim.

## Docs — read before the matching work

- `docs/product-spec.md` — what to build, in which order, and the owner's fixed decisions. Read before adding, cutting or reordering any feature.
- `docs/system-design.md` — modules, storage keys, ad and purchase rules, analytics events, test plan. Read before creating a file, adding a dependency, or touching ads, purchases, storage or the daily tank.
- `docs/design-system.md` — tokens, skins, component specs, accessibility. Read before any change to colour, text, layout, motion, sound or haptics.

A doc and the code disagree: sections marked **(chưa làm)** describe the target, so build toward the doc; anywhere else the code is right, so fix the doc in the same change.

## Owner decisions

Settled; raise a concern once, then follow them.

- Ship to the stores only after every phase is done. The MVP is an internal milestone.
- Android and iOS launch together. Audience is 13 and older.
- Pro is a one-time purchase at 3.99 USD.
- Offline-first: no account, no backend.
- The owner judges the water feel personally and chose to continue without device measurements. Report unmeasured performance as unmeasured.

## Working rules

- Smallest change that fully solves the task. A new dependency, layer or abstraction needs a reason found in `docs/system-design.md`.
- Game logic (`lib/game/`) stays free of Flutter widgets and of services, so it runs under `flutter test` (`test/game_test.dart` enforces the imports).
- New logic (scoring, ad pacing, daily tank generation, storage) lands with a test. Finish every change with `flutter analyze` and `flutter test` both clean.
- From Phase 1 on, colours, sizes and durations come from `lib/theme/tokens.dart` and user-facing text from the `.arb` files. `docs/design-system.md` section 11 lists what still differs from the design.
- The banner appears only on the shelf, an interstitial only on the way from the result card to the shelf or to the page with the challenges, a rewarded ad only when the player asks for a loan. `docs/system-design.md` section 6.1 is the single place for pacing rules, and section 6.2 for the order of consent.
- The app ID `com.xocami.pocketwatertoys` is permanent.

## Things the code does not tell you

- **forge2d 0.15 is a rewrite**: bindings to native Box2D v3, with no `Fixture`, no contact listeners, and rotations as `Rot`. Older forge2d knowledge and most online examples are wrong for it. Read the package source in the pub cache (`.dart_tool/package_config.json` gives the path) before using an API you have not seen in `lib/game/tank_sim.dart`.
- The C library is compiled at build time: Xcode for iOS and macOS tests, the Android NDK for Android.
- The Flutter 3.50 template imports widgets from `package:material_ui/material_ui.dart`; keep using it.
- Water is a velocity field computed in `TankSim.water()`, not particles. Feel constants sit at the top of `lib/game/tank_sim.dart` and were tuned from simulation traces only.
- `test/trace_test.dart` holds the hashes of eleven rounds of random pumping, seven of the first two toys, two of Go Fishing and two of Coin Drop. Box2D repeats bit for bit on this Mac, so a changed hash means the physics changed. A change that does not mean to alter the feel leaves the hashes as they are; a new Flutter or Xcode can change them too.
- `test/challenge_lines.json` holds, for each challenge, presses that earn three stars, and `test/challenges_test.dart` plays them back. They depend on the physics as the hashes of `trace_test.dart` do; `tool/make_challenge_lines.dart` finds new ones.
- `test/daily_test.dart` holds one hash for each toy of ten years of daily tanks and of the sizes in `tank_config.dart` that a daily tank uses (not `narrowHoopHalf`). Before 1.0, replace it when the draw, `TankConfig.valid` or a size changes on purpose. From 1.0 on a day keeps its tank for good, so a change starts on a day and the days before it keep their hash.
- Touch uses raw pointers (`Listener`) so both pumps can be held and a sliding thumb keeps its hold.
- Frame statistics from an emulator or simulator are dominated by the emulated GPU. Only a release build on a real phone answers H6.

## Never verified

On this Mac (2026-12-24): `flutter test` passes, and debug builds run on the iOS Simulator and an Android emulator. Still unknown:

- iOS on a real iPhone beyond the shared picture (#36, 2026-12-28) and a release build on an iPhone 14 Pro Max, where the owner reported that it installs, opens, and plays one round of Ring Toss and one of Water Hoops without a crash (#7, 2026-12-30). No build signed for a store has been tried. An Android release build signed with the debug key runs on a Xiaomi 13T.
- H6 (95% of frames within 16.7 ms on real phones): a Xiaomi 13T passes with 100%; an iPhone and a cheap Android phone are unmeasured. The owner chose to skip the iPhone measurement (#8, 2026-12-30).
- Sound and vibration on an iPhone. The owner approved them on a Xiaomi 13T (2026-12-24), where silent mode was not tried.
- Pro against any store. The rules in `Purchases` are tested with a fake store; `PhoneBilling`, the only code that calls the `in_app_purchase` plugins, has no automated test. Its iOS half was tried by hand against Xcode's local test store (`ios/Runner/Pro.storekit`, iOS Simulator, 2026-12-26): buy, cancel, pending then approved, refund and restore behaved. Its Android half has never talked to Google Play, and neither half has talked to a real store. What it assumes about the Play plugin was read from its source. A debug build has the `.dev` app ID and sees no product on either store; on the iOS Simulator the product comes from `ios/Runner/Pro.storekit`, and only when the app is run from Xcode. Real purchases on both stores wait for #29.

- Ads against real ad units, on a real phone, or in a release build. `Ads` is tested with a fake SDK; `PhoneAds` has no automated test. By hand, with Google's test ad units in debug builds (2026-12-26): on the iOS Simulator and an Android emulator the banner, the interstitial after a result card and the loan for a rewarded ad worked, and `gad_rdp` and the `ads` counts were stored; on iOS also the consent form with `--dart-define=UMP_DEBUG_EEA=true`, ads after "Do not consent", the form again from the settings, and no ad request with Pro; on Android also ads without the four removed permissions and a launch in airplane mode. Before the shelf the app sent nothing on Android and opened no HTTP connection on iOS. Not tried: whether the app's sound still plays after an ad with sound, the consent form on Android, no network on iOS, a real "no fill", the 10-second limits in `PhoneAds`. These wait for #29 and #41.

- Analytics in a release build, on a real phone, or in DebugView. `Analytics` is tested with a fake SDK; `PhoneAnalytics` and `PhoneAds.statisticsAllowed` have no automated test. By hand, in debug builds with a forced EEA (2026-12-26), the Firebase logs on the iOS Simulator and an Android emulator showed collection off after a refusal, on after consent with the ad consents still denied, `round_start` and `pro_view` logged, and collection off and reset after the switch. `round_done`, `pro_purchase` and `ad_shown` were not seen in a log. These wait for #29.

- The challenges with a screen reader. Their screens were looked at in debug builds on the iOS Simulator and an Android emulator, in Vietnamese (2026-12-27); on the emulator, with a test ad unit, the interstitial came on the way from the result card to the page with the challenges. The es, pt, id and ja texts are drafts (#49). The owner played colour match once, on a tank of 4 rings in 2 colours on a Xiaomi 13T through a patch that was not committed (2026-12-27), and found that a ring can be steered to its peg. The owner reported that all 16 challenges can be finished on a real phone (#36, 2026-12-28). The limit of `valid` for narrow hoops comes from the player who pumps at random (`docs/system-design.md` section 4.2): it finished 6400 rounds on valid narrow tanks, one of them after 13568 s. Their goals and press limits come from simulated players.

- The shared picture on an iPad. The owner reported that on a real iPhone it is shared and Save Image puts it in Photos (#36, 2026-12-28). By hand, in debug builds (2026-12-27): on the iOS Simulator the sheet opened after a free round and a challenge, and Save Image asked for permission and put the picture in Photos; on an Android emulator the sheet opened with the picture in all three modes, and a dismissed sheet led back to the result card. The owner shared one from a release build on a Xiaomi 13T (2026-12-27). Not tried: an iPad, refusing the photo permission.

- The backdrops on an iPhone or a cheap Android phone. The owner reported that H6 passes with a release build on a Xiaomi 13T (2026-12-28), without the number. The shelf, both tabs of the sheet and a round of Water Hoops with the pond were looked at in a debug build on the iOS Simulator, in Vietnamese (2026-12-27). The owner approved the three pictures from previews (2026-12-27). The es, pt, id and ja texts are drafts (#49).

- The decors on an iPhone or a cheap Android phone. The owner approved the three decors and reported that H6 passes with a release build on a Xiaomi 13T (2026-12-28), without the number. The shelf, the tab on the sheet, Ring Toss with the starry night and Water Hoops with the candy stripe were looked at in debug builds on the iOS Simulator, and the shared picture was drawn with every decor on the Mac (2026-12-28). The es, pt, id and ja texts are drafts (#49), and whether the three tabs fit in Japanese was not measured, as the tests have no Japanese font.

- The clay look of the user interface on a real phone, on an iPad or with a screen reader. The shelf, the sheet of the skins, the result card, a challenge, the tutorial and every page were looked at in debug builds with a fake store on the iOS Simulator, in English (2026-12-30). The layout tests ran once at 820x1180 and 1024x1366 without an overflow. The result card and the hints now have two shadows over a running tank: what that costs in frame time is unmeasured, also on the Xiaomi 13T.

- Tank Lab with a person, on a real phone or with a screen reader. A player who pumps at random finished all 96 tanks, 20 rounds each (2026-12-30). The drags of thin and thick water (1.3 and 3.0) are the ends of what that player can always finish; how they feel has not been judged. The shelf, the Pro page, the page of Water Hoops and a round on it were looked at in a debug build with a fake store on the iOS Simulator, in Vietnamese (2026-12-30). The es, pt, id and ja texts are drafts.

- The past tanks on a real phone or with a screen reader. The shelf, the calendar and a round were looked at in a debug build with a fake store and a fake clock on the iOS Simulator, in Vietnamese (2026-12-30). The es, pt, id and ja texts are drafts.

- The skins `lime` and `tangerine` on a real phone or with a screen reader. The sheet with the scrolling row was looked at in a debug build on the iOS Simulator, in English (2026-12-30). The owner approved the colours (2026-12-30). The es, pt, id and ja names are drafts.

- The fr, de and ko texts (#44) with a person who speaks them, or on a device. `test/l10n_test.dart` checks their keys and layout; Korean is measured with the square test font, which is wider than a real one.

- The pictures of the ring and the peg of Ring Toss on a real phone. The owner approved them (2026-12-30); H6 is unmeasured with them.

- The pictures of the ball and the hoop of Water Hoops on a real phone. The owner approved them (2026-12-30); H6 is unmeasured with them.

- The prints of the skins and the relief of the case on a phone or a simulator. The owner approved them from pictures (2026-12-31). All six skins on the play screen and as small cases, the three other decors and a shared picture were looked at in pictures drawn on the Mac (2026-12-31); H6 is unmeasured with them. The new names of the plain decor ("Original") in de, es, fr, id, ja, ko and pt are drafts.

- The rubber domes of the pumps on a phone or a simulator, in the tutorial, or in motion. The owner approved them from pictures (2026-12-31). Every skin with every decor was looked at in pictures drawn on the Mac, at rest, held and half full (2026-12-31); H6 is unmeasured with them.

- The picture of the default backdrop on an iPhone or a cheap Android phone. The owner approved it in a release build with test ads on a Xiaomi 13T (2026-12-31), without an H6 number. Whether a first launch, which opens on the tutorial, shows the plain water before the picture was not looked at.

- The cartoon sand floor and the nozzles on an iPhone or a cheap Android phone, or with the reef, the pond and the sunset. The owner approved them in a release build on a Xiaomi 13T (2026-12-31), without an H6 number. All four toys were looked at in a debug build on the iOS Simulator (2026-12-31), before the default backdrop had a picture.

- The effects of a landing (#80) on an iPhone or a cheap Android phone. The owner approved them and reported that H6 passes with a release build on a Xiaomi 13T (2027-01-01), without the number. All four toys were looked at in pictures drawn on the Mac, and the end of a round of Water Hoops with two new records in debug builds on the iOS Simulator, in English, with and without reduced motion (2027-01-01).

- The light behind a target and the near miss (#81) with a person or on a real phone: how the light, the shaking and the sound feel, and whether one a second is too often, are for the owner to judge. A player who pumps at random has about 9 near misses in a round of Go Fishing, 7 in Coin Drop and hardly any in the other two (20 rounds each, 2027-01-01). The light was looked at on all four toys in pictures drawn on the Mac, and two near misses and a hooked fish in a debug build on the iOS Simulator, in English (2027-01-01). Nobody has heard the sound; H6 is unmeasured with the lights.

- Go Fishing with a person or on a real phone. A player who pumps at random finished 100 rounds on its free tank (median 317 s, longest 907 s) and 600 rounds on 200 tanks with three lures (2026-12-30). The size of a fish, how hard it turns its mouth up, the reach of a bite (0.35) and the speed of the way up are first numbers from simulation: how they feel has not been judged. The owner chose the shelf with two tiers (2026-12-30) and has not seen it on a phone: on a small one the button for the looks of Go Fishing and the cards of the challenges and of Pro are below the screen at launch. The shelf, its scrolling, the sheet of Go Fishing and a round with one fish hooked were looked at in a debug build on the iOS Simulator, in English (2026-12-30). The es, pt, id and ja names are drafts. The owner approved the pictures of the fish and the hook (2026-12-30); H6 is unmeasured with them.

- Coin Drop with a person or on a real phone. A player who pumps at random finished 400 rounds on its free tank (median 261 s, longest 767 s) and 100 rounds on each of five other layouts of the banks (2026-12-30). The size of a coin, how hard it turns onto its edge, the reach of a slot (0.3) and the time on it (0.25 s) are first numbers from simulation: how they feel has not been judged, but the owner approved the pictures of the bank and the coin (2026-12-30). The tank with the pictures was looked at in a debug build on the iOS Simulator, and with every decor in pictures drawn on the Mac (2026-12-30); H6 is unmeasured with them. The shelf with four toys and a round with one coin in a bank were looked at in a debug build on the iOS Simulator, in English (2026-12-30). The texts of its hint in de, es, fr, id, ja, ko and pt are drafts, and nobody has tried whether the hint helps. On a screen from 488 to 639 wide the fourth toy stands alone on the second tier; that was only measured in a widget test. The es, pt, id and ja names are drafts.

- The daily tanks with a person. A player who pumps at random finished the tank of every day from 2027 to 2036 for both toys (2026-12-27), with four hours for a round: two Ring Toss rounds took more than one. Nobody has played one through. The owner reported that on a real phone the tank changes at local midnight in at least 3 time zones (#36, 2026-12-28).

## Agent skills

### Issue tracker

Issues and specs live in GitHub Issues on `hungle91/pocketwatertoys`, managed with `gh`. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
