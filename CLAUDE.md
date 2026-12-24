# Pocket Water Toys

Flutter game for Android and iOS: a shelf of 90s-style handheld water toys (pump water, land rings on pegs and balls in hoops). Solo developer, built with Claude Code on a Mac Mini. Reply to the owner in Vietnamese.

Status: Phase 0 prototype exists; Phase 1 (internal MVP) is next. The current phase and what is left are in `docs/product-spec.md` section 7 — update that table when a phase item is finished.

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
- Game logic (`lib/sim.dart` now, `lib/game/` later) stays free of Flutter widgets and of services, so it runs under `flutter test`.
- New logic (scoring, ad pacing, daily tank generation, storage) lands with a test. Finish every change with `flutter analyze` and `flutter test` both clean.
- From Phase 1 on, colours, sizes and durations come from `lib/theme/tokens.dart` and user-facing text from the `.arb` files. The prototype still hardcodes both; `docs/design-system.md` section 11 lists what to migrate.
- Ads appear only on the shelf and the result overlay. `docs/system-design.md` section 6.1 is the single place for pacing rules.
- The app ID `com.xocami.pocketwatertoys` is permanent.

## Things the code does not tell you

- **forge2d 0.15 is a rewrite**: bindings to native Box2D v3, with no `Fixture`, no contact listeners, and rotations as `Rot`. Older forge2d knowledge and most online examples are wrong for it. Read the package source in the pub cache (`.dart_tool/package_config.json` gives the path) before using an API you have not seen in `lib/sim.dart`.
- The C library is compiled at build time: Xcode for iOS and macOS tests, the Android NDK for Android.
- The Flutter 3.50 template imports widgets from `package:material_ui/material_ui.dart`; keep using it.
- Water is a velocity field computed in `TankSim.water()`, not particles. Feel constants sit at the top of `lib/sim.dart` and were tuned from simulation traces only.
- Touch uses raw pointers (`Listener`) so both pumps can be held and a sliding thumb keeps its hold.
- Frame statistics from an emulator or simulator are dominated by the emulated GPU. Only a release build on a real phone answers H6.

## Never verified

Everything so far was built and run on Windows with an Android emulator. Treat these as unknown until checked on this Mac:

- iOS has never been built or run.
- `flutter test` has never run on macOS (it compiles Box2D for the host).
- H6 (95% of frames within 16.7 ms on real phones) is unmeasured.
