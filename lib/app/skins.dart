import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../sim.dart';
import '../theme/skins.dart';
import '../theme/tokens.dart';

const _defaults = {Toy.rings: Skin.sunny, Toy.hoops: Skin.bubblegum};

/// Finished rounds, over all toys, that open [Skin.mint].
const mintRounds = 10;

/// Whether the player may use [skin] at [now].
bool canWear(Skin skin, Progress progress, DateTime now) {
  if (skin.isPro) {
    final loan = progress.borrowed;
    return loan != null && loan.skin == skin.name && now.isBefore(loan.until);
  }
  return skin != Skin.mint || progress.roundsDone >= mintRounds;
}

/// The skin [toy] wears: the one picked for it, or the one before when that can
/// no longer be used.
Skin skinOf(Toy toy, Store store, DateTime now) {
  final Settings(:skins, :freeSkins) = store.settings;
  for (final name in [skins[toy.name], freeSkins[toy.name]]) {
    final skin = Skin.values.asNameMap()[name];
    if (skin != null && canWear(skin, store.progress, now)) return skin;
  }
  return _defaults[toy]!;
}

void pickSkin(Store store, Toy toy, Skin skin) {
  final Settings(:skins, :freeSkins) = store.settings;
  store.settings = store.settings.copyWith(
    skins: {...skins, toy.name: skin.name},
    freeSkins: skin.isPro ? null : {...freeSkins, toy.name: skin.name},
  );
}

/// Lends a Pro [skin] to every toy. Only [toy] puts it on.
void borrowSkin(Store store, Toy toy, Skin skin, DateTime now) {
  // The others keep what they wear now: one that wore the last loan to its end
  // would put the skin on again.
  final worn = {for (final t in Toy.values) t.name: skinOf(t, store, now).name};
  store.progress = store.progress.copyWith(
    borrowed: (skin: skin.name, until: now.toUtc().add(SkinTokens.loan)),
  );
  store.settings = store.settings.copyWith(
    skins: {...worn, toy.name: skin.name},
  );
}

String skinName(AppLocalizations l10n, Skin skin) => switch (skin) {
  Skin.sunny => l10n.skinSunny,
  Skin.bubblegum => l10n.skinBubblegum,
  Skin.mint => l10n.skinMint,
  Skin.grape => l10n.skinGrape,
};

/// Lets the player change the skin of [toy], called [toyName] on the shelf. The
/// shelf stays in view, because the toy on it changes at once.
Future<void> showSkinSheet(
  BuildContext context,
  Toy toy,
  String toyName, {
  required Store store,
  required Feedback feedback,
}) {
  final (duration, curve) = Motion.base;
  return showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.card,
    barrierColor: AppColors.shade.withValues(alpha: 0),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
    ),
    sheetAnimationStyle: AnimationStyle(duration: duration, curve: curve),
    builder: (_) => _SkinSheet(toy, toyName, store: store, feedback: feedback),
  );
}

class _SkinSheet extends StatefulWidget {
  const _SkinSheet(
    this.toy,
    this.toyName, {
    required this.store,
    required this.feedback,
  });

  final Toy toy;
  final String toyName;
  final Store store;
  final Feedback feedback;

  @override
  State<_SkinSheet> createState() => _SkinSheetState();
}

class _SkinSheetState extends State<_SkinSheet> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // A borrowed skin may have run out in the meantime.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _pick(Skin skin) {
    final store = widget.store;
    if (canWear(skin, store.progress, DateTime.now())) {
      widget.feedback.tap();
      pickSkin(store, widget.toy, skin);
    } else {
      widget.feedback.locked();
      // Draws the lock of a loan that has just run out.
      setState(() {});
    }
  }

  Widget _choices() {
    final progress = widget.store.progress;
    final now = DateTime.now();
    final worn = skinOf(widget.toy, widget.store, now);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final skin in Skin.values)
          Expanded(
            child: _SkinChoice(
              skin,
              selected: skin == worn,
              locked: !canWear(skin, progress, now),
              roundsDone: progress.roundsDone,
              onTap: () => _pick(skin),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppLocalizations.of(context).skinTitle(widget.toyName),
            textAlign: TextAlign.center,
            style: AppText.heading,
          ),
          const SizedBox(height: Space.md),
          ListenableBuilder(
            listenable: widget.store,
            builder: (_, _) => _choices(),
          ),
        ],
      ),
    ),
  );
}

class _SkinChoice extends StatelessWidget {
  const _SkinChoice(
    this.skin, {
    required this.selected,
    required this.locked,
    required this.roundsDone,
    required this.onTap,
  });

  final Skin skin;
  final bool selected, locked;
  final int roundsDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(SkinSheetTokens.border),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    Radii.md + 2 * SkinSheetTokens.border,
                  ),
                  border: Border.all(
                    width: SkinSheetTokens.border,
                    color: selected ? AppColors.action : AppColors.card,
                  ),
                ),
                child: Container(
                  width: SkinSheetTokens.width,
                  height: SkinSheetTokens.height,
                  padding: const EdgeInsets.all(Space.sm),
                  decoration: BoxDecoration(
                    color: skin.caseColor,
                    borderRadius: BorderRadius.circular(Radii.md),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox.square(
                        dimension: SkinSheetTokens.mark,
                        child: selected || locked
                            ? DecoratedBox(
                                decoration: const BoxDecoration(
                                  color: AppColors.card,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  locked ? Icons.lock : Icons.check,
                                  size: SkinSheetTokens.markIcon,
                                  color: locked
                                      ? AppColors.ink
                                      : AppColors.action,
                                  semanticLabel: locked
                                      ? l10n.skinLocked
                                      : null,
                                ),
                              )
                            : null,
                      ),
                      SkinButtons(skin, size: SkinSheetTokens.button),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                skinName(l10n, skin),
                textAlign: TextAlign.center,
                style: AppText.label,
              ),
              if (locked && skin.isPro)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                  decoration: BoxDecoration(
                    color: AppColors.pro,
                    borderRadius: BorderRadius.circular(Radii.full),
                  ),
                  child: Text(l10n.pro, style: AppText.caption),
                )
              else if (locked)
                Text(
                  l10n.skinRoundsLeft(mintRounds - roundsDone),
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.inkMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SkinButtons extends StatelessWidget {
  const SkinButtons(this.skin, {super.key, required this.size});

  final Skin skin;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      for (var i = 0; i < 2; i++)
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: skin.button,
            shape: BoxShape.circle,
            border: Border.all(color: skin.buttonRim, width: size / 8),
          ),
        ),
    ],
  );
}
