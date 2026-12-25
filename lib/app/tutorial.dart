import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../sim.dart';
import '../theme/tokens.dart';
import 'result.dart';
import 'skins.dart';
import 'tank_view.dart';
import 'tutorial_game.dart';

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
  late final TutorialGame game = TutorialGame(
    skin: skinOf(Toy.rings, widget.store, DateTime.now()),
    onHint: () => setState(() {}),
    onPress: _feedback.press,
    onEmpty: _feedback.pumpEmpty,
    onHit: _feedback.hit,
    onLand: (_) {
      _feedback.score();
      _finish();
    },
    onStep: (dt) => _feedback.pump(
      dt,
      jets: [for (final pump in game.sim.pumps) pump.jet],
      push: game.sim.push,
    ),
  );
  late final AppLifecycleListener _lifecycle;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: game.letGo);
  }

  /// The first ring on a peg ends the tutorial, whatever the step.
  void _finish() {
    if (_done) return;
    game.finish();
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
    final hint = game.lesson.hint;
    final text = switch (hint) {
      TutorialHint.hold => l10n.tutorialHold,
      TutorialHint.holdDone => l10n.tutorialHoldDone,
      TutorialHint.release => l10n.tutorialRelease,
      TutorialHint.releaseDone => l10n.tutorialReleaseDone,
      TutorialHint.stir => l10n.tutorialStir,
      TutorialHint.counter => l10n.tutorialCounter,
      TutorialHint.counterDone => l10n.tutorialCounterDone,
      TutorialHint.aim => l10n.tutorialAim,
    };
    final (duration, curve) = game.reduceMotion ? Motion.fast : Motion.pop;
    return IgnorePointer(
      child: TweenAnimationBuilder(
        key: ValueKey(hint),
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
              horizontal: Space.xl,
              vertical: Space.md,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.lg,
              vertical: Space.sm,
            ),
            decoration: BoxDecoration(
              color: hint.praise ? AppColors.success : AppColors.action,
              borderRadius: BorderRadius.circular(Radii.md),
              boxShadow: Shadows.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.sm,
              children: [
                if (hint.praise) const Icon(Icons.check, color: AppColors.card),
                Flexible(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: AppText.heading.copyWith(color: AppColors.card),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dots() {
    final now = game.lesson.hint;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: Space.sm,
      children: [
        for (var step = 0; step < TutorialHint.steps; step++)
          Container(
            width: step == now.step
                ? TutorialTokens.dotNow
                : TutorialTokens.dot,
            height: step == now.step
                ? TutorialTokens.dotNow
                : TutorialTokens.dot,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: step < now.step || step == now.step && now.praise
                  ? AppColors.success
                  : step == now.step
                  ? AppColors.action
                  : AppColors.card,
              border: Border.all(color: AppColors.ink),
            ),
          ),
      ],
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
                    child: _done
                        ? null
                        : Stack(
                            children: [
                              Center(child: _dots()),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.ink,
                                    minimumSize: const Size.square(touchMin),
                                    textStyle: AppText.label,
                                  ),
                                  onPressed: _skip,
                                  child: Text(l10n.tutorialSkip),
                                ),
                              ),
                            ],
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
