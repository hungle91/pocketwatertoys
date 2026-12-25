import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../sim.dart';
import '../tank_game.dart';
import '../theme/tokens.dart';
import 'result.dart';
import 'tank_view.dart';

enum TutorialStep { hold, release, counter, aim }

/// A swirl above this is plain to see; a full pump makes about 8.
const _swirlThreshold = 1.0;

/// Follows what the player does in the tank and tells which hint to show. It
/// only watches: the pumps work the same in every step.
class Lesson {
  Lesson(this._sim);

  final TankSim _sim;

  var step = TutorialStep.hold;

  /// The pump the hint points at.
  int? pump = 0;

  var _held = [false, false];

  /// To be called every frame.
  void update() {
    final pumps = _sim.pumps;
    final before = _held;
    _held = [for (final p in pumps) p.held];
    switch (step) {
      case TutorialStep.hold:
        final held = _held.indexOf(true);
        if (held >= 0) pump = held;
        final empty = pumps.indexWhere((p) => p.air == 0);
        if (empty >= 0) {
          step = TutorialStep.release;
          pump = empty;
        }
      case TutorialStep.release:
        if (pumps[pump!].air == 1) step = TutorialStep.counter;
      case TutorialStep.counter:
        // The left pump makes the positive swirl.
        final against = _sim.swirl > _swirlThreshold ? 1 : 0;
        pump = against;
        if (_sim.swirl.abs() > _swirlThreshold &&
            _held[against] &&
            !before[against]) {
          step = TutorialStep.aim;
          pump = null;
        }
      case TutorialStep.aim:
    }
  }
}

/// Teaches the pumps on Ring Toss with three rings. Not a round: it stores
/// nothing but that it was seen.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({
    super.key,
    required this.store,
    required this.feedback,
  });

  final Store store;
  final Feedback feedback;

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  late final Feedback _feedback = widget.feedback;
  late final TankGame game = TankGame(
    Toy.rings,
    pieceCount: 3,
    onPress: _feedback.press,
    onEmpty: _feedback.pumpEmpty,
    onHit: _feedback.hit,
    onLand: (_) {
      _feedback.score();
      _finish();
    },
    onStep: (dt) {
      _feedback.pump(
        dt,
        jets: [for (final pump in game.sim.pumps) pump.jet],
        push: game.sim.push,
      );
      if (!_done) _follow();
    },
  );
  late final _lesson = Lesson(game.sim);
  late final AppLifecycleListener _lifecycle;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: game.letGo);
  }

  void _follow() {
    final before = _lesson.step;
    _lesson.update();
    game.hintPump = _lesson.pump;
    if (_lesson.step != before) setState(() {});
  }

  /// The first ring on a peg ends the tutorial, whatever the step.
  void _finish() {
    if (_done) return;
    game.hintPump = null;
    _markSeen();
    setState(() => _done = true);
  }

  void _markSeen() {
    final progress = widget.store.progress;
    if (!progress.tutorialSeen) {
      widget.store.progress = progress.copyWith(tutorialSeen: true);
    }
  }

  void _leave() {
    // The screen stays until the next one has slid in. No ring may land by
    // then, and the idle pumps must not silence those of a round.
    game.pauseEngine();
    game.letGo();
    _feedback.stopPump();
    _markSeen();
  }

  void _skip() {
    _feedback.tap();
    Navigator.of(context).pop();
  }

  void _toShelf() {
    _feedback.tap();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _play() {
    _feedback.tap();
    _leave();
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil('/${Toy.rings.name}', (route) => route.isFirst);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Widget _hint(AppLocalizations l10n) {
    final text = switch (_lesson.step) {
      TutorialStep.hold => l10n.tutorialHold,
      TutorialStep.release => l10n.tutorialRelease,
      TutorialStep.counter => l10n.tutorialCounter,
      TutorialStep.aim => l10n.tutorialAim,
    };
    final (duration, curve) = game.reduceMotion ? Motion.fast : Motion.pop;
    return IgnorePointer(
      child: TweenAnimationBuilder(
        key: ValueKey(_lesson.step),
        tween: Tween(begin: 0.0, end: 1.0),
        duration: duration,
        curve: curve,
        builder: (_, value, card) => game.reduceMotion
            ? Opacity(opacity: value, child: card)
            : Transform.scale(scale: value, child: card),
        child: Semantics(
          liveRegion: true,
          child: Container(
            margin: const EdgeInsets.symmetric(
              horizontal: Space.xxl,
              vertical: Space.lg,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(Radii.md),
              boxShadow: Shadows.sm,
            ),
            child: Text(text, textAlign: TextAlign.center, style: AppText.body),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    game.reduceMotion =
        widget.store.settings.reduceMotion ||
        MediaQuery.disableAnimationsOf(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: game.backgroundColor(),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  SizedBox(
                    height: PlayBarTokens.height,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _done
                          ? null
                          : TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.ink,
                                minimumSize: const Size.square(touchMin),
                                textStyle: AppText.label,
                              ),
                              onPressed: _skip,
                              child: Text(l10n.tutorialSkip),
                            ),
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [TankView(game), if (!_done) _hint(l10n)],
                    ),
                  ),
                ],
              ),
              if (_done)
                Align(
                  alignment: const Alignment(0, -0.2),
                  child: DoneCard(
                    title: l10n.tutorialDone,
                    playLabel: l10n.tutorialPlay,
                    onPlay: _play,
                    onShelf: _toShelf,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
