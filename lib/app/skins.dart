import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/ads.dart';
import '../services/analytics.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../game/daily.dart';
import '../game/tank_config.dart';
import '../theme/skins.dart';
import '../theme/tokens.dart';
import 'backdrops.dart';
import 'clay.dart';
import 'decors.dart';
import 'milestones.dart';
import 'sheet_choice.dart';
import 'skin_case.dart';

const _defaults = {
  Toy.rings: Skin.sunny,
  Toy.hoops: Skin.bubblegum,
  Toy.fishing: Skin.sunny,
  Toy.coins: Skin.bubblegum,
};

/// What opens [Skin.mint].
const mintMilestone = Milestone(MilestoneKind.rounds, 10);

/// Whether the player may use [skin] at [now].
bool canWear(Skin skin, Store store, DateTime now) {
  if (skin.isPro) {
    if (store.pro) return true;
    final loan = store.progress.borrowed;
    return loan != null && loan.skin == skin.name && now.isBefore(loan.until);
  }
  return skin != Skin.mint || mintMilestone.isReached(store);
}

/// The skin [toy] wears: the one picked for it, or the one before when that can
/// no longer be used.
Skin skinOf(Toy toy, Store store, DateTime now) {
  final Settings(:skins, :freeSkins) = store.settings;
  for (final name in [skins[toy.name], freeSkins[toy.name]]) {
    final skin = Skin.values.asNameMap()[name];
    if (skin != null && canWear(skin, store, now)) {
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
  Skin.lime => l10n.skinLime,
  Skin.tangerine => l10n.skinTangerine,
};

/// Lets the player change the skin, the backdrop and the decor of [toy], called
/// [toyName] on the shelf. The shelf stays in view, because the toy on it
/// changes at once. [clock] tells the day of a streak.
Future<void> showSkinSheet(
  BuildContext context,
  Toy toy,
  String toyName, {
  required Store store,
  required Feedback feedback,
  required Ads ads,
  required DateTime Function() clock,
}) {
  final (duration, curve) = Motion.base;
  return showModalBottomSheet(
    context: context,
    // As high as its content: the offer of a locked skin and large text need
    // more than the usual share of the screen.
    isScrollControlled: true,
    useSafeArea: true,
    // The sheet draws itself, for its shadow.
    backgroundColor: AppColors.clear,
    barrierColor: AppColors.shade.withValues(alpha: 0),
    sheetAnimationStyle: AnimationStyle(duration: duration, curve: curve),
    builder: (_) => _SkinSheet(
      toy,
      toyName,
      store: store,
      feedback: feedback,
      ads: ads,
      clock: clock,
    ),
  );
}

enum _Tab { skins, backdrops, decors }

class _SkinSheet extends StatefulWidget {
  const _SkinSheet(
    this.toy,
    this.toyName, {
    required this.store,
    required this.feedback,
    required this.ads,
    required this.clock,
  });

  final Toy toy;
  final String toyName;
  final Store store;
  final Feedback feedback;
  final Ads ads;
  final DateTime Function() clock;

  @override
  State<_SkinSheet> createState() => _SkinSheetState();
}

class _SkinSheetState extends State<_SkinSheet> {
  late final AppLifecycleListener _lifecycle;

  /// The skin the sheet opened with, and the key that finds it in the row to
  /// scroll it into view.
  late final Skin _opened;
  final _openedKey = GlobalKey();

  /// The locked Pro skin that was tapped last. Its offer stays until the sheet
  /// closes.
  Skin? _wanted;

  _Tab _tab = _Tab.skins;

  /// The ad of a loan loads or plays; the last one asked for was not there.
  bool _watching = false, _noAd = false;

  @override
  void initState() {
    super.initState();
    // A borrowed skin may have run out in the meantime.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
    _opened = skinOf(widget.toy, widget.store, DateTime.now());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Only the row: Scrollable.ensureVisible would scroll the sheet too.
      final opened = _openedKey.currentContext!;
      Scrollable.of(opened).position
          .ensureVisible(opened.findRenderObject()!, alignment: 0.5);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool _canWear(Skin skin, DateTime now) => canWear(skin, widget.store, now);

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
        LayoutBuilder(
          builder: (_, constraints) {
            final fit =
                constraints.maxWidth /
                MediaQuery.textScalerOf(context).scale(SkinSheetTokens.choice);
            // All of them, or some and half of the next, to show that there
            // are more.
            final shown = fit >= Skin.values.length
                ? Skin.values.length
                : math.max(1, (fit - 0.5).floor()) + 0.5;
            final width = constraints.maxWidth / shown;
            return SingleChildScrollView(
              // Keeps its place while another tab is looked at.
              key: const PageStorageKey('skins'),
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final skin in Skin.values)
                    SizedBox(
                      key: skin == _opened ? _openedKey : null,
                      width: width,
                      child: SheetChoice(
                        name: skinName(l10n, skin),
                        selected: skin == worn,
                        locked: !_canWear(skin, now),
                        onTap: () => _pick(skin),
                        picture: (mark) => SkinCase(skin, mark: mark),
                        note: switch (loanHoursLeft(
                          skin,
                          progress,
                          now,
                          pro: pro,
                        )) {
                          final hours? => ChoiceNote(l10n.skinHoursLeft(hours)),
                          _ when _canWear(skin, now) => null,
                          _ when skin.isPro => const ProBadge(),
                          _ => ChoiceNote(
                            mintMilestone.leftText(
                              l10n,
                              widget.store,
                              dayKey(widget.clock()),
                            ),
                          ),
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        if (wanted != null && !_canWear(wanted, now)) ...[
          const SizedBox(height: Space.sm),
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
            runSpacing: Space.xs,
            children: [
              FilledButton(
                style: offerButton,
                onPressed: _openPro,
                child: Text(l10n.skinUnlock),
              ),
              OutlinedButton.icon(
                clipBehavior: Clip.none,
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
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.lg)),
        boxShadow: Shadows.claySheet,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.sm,
            Space.lg,
            Space.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Large text shrinks to one line, so that the sheet stays low.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(widget.toyName, style: AppText.heading),
                ),
              ),
              // The tabs bring space of their own above and below.
              Segments(
                {
                  _Tab.skins: l10n.tabSkins,
                  _Tab.backdrops: l10n.tabBackdrops,
                  _Tab.decors: l10n.tabDecors,
                },
                picked: _tab,
                onPick: (tab) {
                  widget.feedback.tap();
                  setState(() => _tab = tab);
                },
              ),
              ListenableBuilder(
                listenable: widget.store,
                builder: (_, _) => switch (_tab) {
                  _Tab.skins => _choices(l10n),
                  _Tab.backdrops => BackdropChoices(
                    widget.toy,
                    store: widget.store,
                    feedback: widget.feedback,
                    day: dayKey(widget.clock()),
                  ),
                  _Tab.decors => DecorChoices(
                    widget.toy,
                    skin: skinOf(widget.toy, widget.store, DateTime.now()),
                    store: widget.store,
                    feedback: widget.feedback,
                    day: dayKey(widget.clock()),
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three choices side by side, by their names.
class Segments<T> extends StatelessWidget {
  const Segments(
    this.names, {
    super.key,
    required this.picked,
    required this.onPick,
  });

  final Map<T, String> names;
  final T picked;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) =>
      // They have the full width, and larger text would still not fit.
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: SkinSheetTokens.tabTextScale,
        child: SegmentedButton(
          expandedInsets: EdgeInsets.zero,
          // Its mark would leave no room for three names.
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            foregroundColor: AppColors.ink,
            backgroundColor: AppColors.cardSky,
            selectedForegroundColor: AppColors.onAction,
            selectedBackgroundColor: AppColors.action,
            side: BorderSide(
              color: clayBorder(AppColors.cardSky),
              width: ClayTokens.border,
            ),
            // Named, so that a test does not measure the wide test font.
            textStyle: TextTheme.of(context).labelLarge!.merge(AppText.label),
          ),
          segments: [
            for (final MapEntry(key: value, value: name) in names.entries)
              ButtonSegment(value: value, label: Text(name)),
          ],
          selected: {picked},
          onSelectionChanged: (selected) => onPick(selected.single),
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
