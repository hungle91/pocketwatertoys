# Pocket Water Toys

Handheld water toys for Android and iOS. Flutter, Flame (game loop), Forge2D (native Box2D v3).
App ID `com.xocami.pocketwatertoys`. Current state: Phase 1, step 1 done (Ring Toss with 10 rings on 2 pegs, Water Hoops with 8 balls in 3 hoops, shelf mock-up).

Docs: `docs/product-spec.md`, `docs/system-design.md`, `docs/design-system.md`. Agent context: `CLAUDE.md`.

## Setup on the Mac

Needs Flutter 3.50 or later, Xcode 26 or later, and the Android SDK with an NDK. Then:

    flutter doctor        # everything it flags must be fixed first
    flutter pub get
    flutter test          # physics rules; compiles Box2D for macOS on first run

## Run

    flutter run --release             # on a connected phone
    flutter build apk --release       # Android
    flutter build ipa                 # iOS, after setting the signing team in ios/Runner.xcworkspace

iOS has run as a debug build on the Simulator only; expect first-run fixes on a real iPhone.

## How to play

Hold a pump: the jet builds while you hold and the pump runs out of air after about 1.6 s.
The left pump turns the water clockwise, the right pump counter-clockwise, so the opposite pump stops a drift.
A round ends when every ring is on a peg or every ball is in the net.

## Measurements built into the prototype

The end of the settings page shows the rounds finished this session and the share of gameplay frames that took at most
16.7 ms (build + raster). The same line is logged with the tag `H6` when you leave a toy.
Only a release build on a real phone gives a valid number.
