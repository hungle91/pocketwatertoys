import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/ads.dart';
import '../services/analytics.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../game/tank_config.dart';
import '../theme/skins.dart';
import '../theme/tokens.dart';

const _defaults = {Toy.rings: Skin.sunny, Toy.hoops: Skin.bubblegum};

/// Finished rounds, over all toys, that open [Skin.mint].
const mintRounds = 10;

/// Whether the player may use [skin] at [now].
bool canWear(Skin skin, Progress progress, DateTime now, {required bool pro}) {
  if (skin.isPro) {
    if (pro) return true;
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
    if (skin != null && canWear(skin, store.progress, now, pro: store.pro)) {
      return skin;
    }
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

/// Lends a Pro [skin] to every toy, in place of the loan before. Only [toy]
/// puts it on.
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

/// The hours left of the loan of [skin], rounded up. Null when it is not worn
/// on loan.
int? loanHoursLeft(
  Skin skin,
  Progress progress,
  DateTime now, {
  required bool pro,
}) {
  final loan = progress.borrowed;
  if (pro || loan == null || loan.skin != skin.name) return null;
  final left = loan.until.difference(now);
  if (left <= Duration.zero) return null;
  return (left.inMicroseconds / Duration.microsecondsPerHour).ceil();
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
  required Ads ads,
}) {
  final (duration, curve) = Motion.base;
  return showModalBottomSheet(
    context: context,
    // As high as its content: the offer of a locked skin and large text need
    // more than the usual share of the screen.
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.card,
    barrierColor: AppColors.shade.withValues(alpha: 0),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
    ),
    sheetAnimationStyle: AnimationStyle(duration: duration, curve: curve),
    builder: (_) =>
        _SkinSheet(toy, toyName, store: store, feedback: feedback, ads: ads),
  );
}

class _SkinSheet extends StatefulWidget {
  const _SkinSheet(
    this.toy,
    this.toyName, {
    required this.store,
    required this.feedback,
    required this.ads,
  });

  final Toy toy;
  final String toyName;
  final Store store;
  final Feedback feedback;
  final Ads ads;

  @override
  State<_SkinSheet> createState() => _SkinSheetState();
}

class _SkinSheetState extends State<_SkinSheet> {
  late final AppLifecycleListener _lifecycle;

  /// The locked Pro skin that was tapped last. Its offer stays until the sheet
  /// closes.
  Skin? _wanted;

  /// The ad of a loan loads or plays; the last one asked for was not there.
  bool _watching = false, _noAd = false;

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

  bool _canWear(Skin skin, DateTime now) =>
      canWear(skin, widget.store.progress, now, pro: widget.store.pro);

  void _pick(Skin skin) {
    if (_canWear(skin, DateTime.now())) {
      widget.feedback.tap();
      pickSkin(widget.store, widget.toy, skin);
    } else {
      widget.feedback.locked();
      // Also draws the lock of a loan that has just run out.
      setState(() {
        if (skin.isPro) _wanted = skin;
      });
      if (skin.isPro) widget.ads.prepareLoan();
    }
  }

  Future<void> _borrow(Skin skin) async {
    final _SkinSheet(:store, :toy, :feedback, :ads) = widget;
    feedback.tap();
    setState(() {
      _watching = true;
      _noAd = false;
    });
    final result = await ads.watchForLoan(
      () => borrowSkin(store, toy, skin, DateTime.now()),
    );
    if (!mounted) return;
    setState(() {
      _watching = false;
      _noAd = result == LoanResult.unavailable;
    });
  }

  void _openPro() {
    widget.feedback.tap();
    Navigator.of(context).pushNamed('/pro', arguments: ProSource.skin);
  }

  Widget _choices(AppLocalizations l10n) {
    final now = DateTime.now();
    final worn = skinOf(widget.toy, widget.store, now);
    final wanted = _wanted;
    final Store(:progress, :pro) = widget.store;
    final loansLeft = widget.ads.loansLeft;
    // Narrower than usual, so that the two buttons of an offer share a row on
    // a small phone. The font is the one of the theme: a button label names
    // none, and a test would measure it in the wide test font.
    final offerButton = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: Space.lg),
      ),
      textStyle: WidgetStatePropertyAll(
        TextTheme.of(context).labelLarge!.merge(AppText.label),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final skin in Skin.values)
              Expanded(
                child: _SkinChoice(
                  skin,
                  selected: skin == worn,
                  locked: !_canWear(skin, now),
                  roundsDone: progress.roundsDone,
                  hoursLeft: loanHoursLeft(skin, progress, now, pro: pro),
                  onTap: () => _pick(skin),
                ),
              ),
          ],
        ),
        if (wanted != null && !_canWear(wanted, now)) ...[
          const SizedBox(height: Space.md),
          Semantics(
            liveRegion: true,
            // In place of the offer, so that the sheet does not grow.
            child: Text(
              _noAd
                  ? l10n.adUnavailable
                  : l10n.skinIsPro(skinName(l10n, wanted)),
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
          ),
          const SizedBox(height: Space.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              FilledButton(
                style: offerButton,
                onPressed: _openPro,
                child: Text(l10n.skinUnlock),
              ),
              OutlinedButton.icon(
                style: offerButton,
                onPressed: _watching || loansLeft <= 0
                    ? null
                    : () => _borrow(wanted),
                icon: _watching
                    ? const SizedBox.square(
                        dimension: ProTokens.spinner,
                        child: CircularProgressIndicator(
                          strokeWidth: ProTokens.spinnerWidth,
                          color: AppColors.inkDisabled,
                        ),
                      )
                    : const Icon(Icons.smart_display),
                label: Text(
                  loansLeft > 0 ? l10n.skinBorrow : l10n.skinNoLoansLeft,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.skinTitle(widget.toyName),
              textAlign: TextAlign.center,
              style: AppText.heading,
            ),
            const SizedBox(height: Space.md),
            ListenableBuilder(
              listenable: widget.store,
              builder: (_, _) => _choices(l10n),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkinChoice extends StatelessWidget {
  const _SkinChoice(
    this.skin, {
    required this.selected,
    required this.locked,
    required this.roundsDone,
    required this.hoursLeft,
    required this.onTap,
  });

  final Skin skin;
  final bool selected, locked;
  final int roundsDone;
  final int? hoursLeft;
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
                child: SkinCase(
                  skin,
                  mark: selected || locked
                      ? DecoratedBox(
                          decoration: const BoxDecoration(
                            color: AppColors.card,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            locked ? Icons.lock : Icons.check,
                            size: SkinSheetTokens.markIcon,
                            color: locked ? AppColors.ink : AppColors.action,
                            semanticLabel: locked ? l10n.skinLocked : null,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                skinName(l10n, skin),
                textAlign: TextAlign.center,
                style: AppText.label,
              ),
              if (locked && skin.isPro)
                const ProBadge()
              else if (locked)
                Text(
                  l10n.skinRoundsLeft(mintRounds - roundsDone),
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.inkMuted),
                )
              else if (hoursLeft case final hours?)
                Text(
                  l10n.skinHoursLeft(hours),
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

/// A small toy case in [skin], with room for a [mark] above its buttons.
class SkinCase extends StatelessWidget {
  const SkinCase(this.skin, {super.key, this.mark});

  final Skin skin;
  final Widget? mark;

  @override
  Widget build(BuildContext context) => Container(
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
        SizedBox.square(dimension: SkinSheetTokens.mark, child: mark),
        SkinButtons(skin, size: SkinSheetTokens.button),
      ],
    ),
  );
}

class ProBadge extends StatelessWidget {
  const ProBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: Space.sm),
    decoration: BoxDecoration(
      color: AppColors.pro,
      borderRadius: BorderRadius.circular(Radii.full),
    ),
    child: Text(AppLocalizations.of(context).pro, style: AppText.caption),
  );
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
