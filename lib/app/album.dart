import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/stickers.dart';
import '../theme/tokens.dart';
import 'clay.dart';
import 'tank_view.dart';

const albumRoute = '/album';

/// The stickers the player has: one for each daily tank that was finished on
/// its day, over all toys. Nothing is stored about them: those days only grow.
Iterable<Sticker> stickersOf(Store store) => Sticker.values.take(
  store.daily.done.values.fold(0, (sum, days) => sum + days.length),
);

/// How many stickers the player has, such as "5 / 24".
class StickerCount extends StatelessWidget {
  const StickerCount(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final count = stickersOf(store).length;
    final total = Sticker.values.length;
    return Text(
      '$count / $total',
      semanticsLabel: AppLocalizations.of(context).stickersOf(count, total),
      style: AppText.label,
    );
  }
}

/// Every sticker, in the order in which they open.
class AlbumScreen extends StatelessWidget {
  const AlbumScreen({super.key, required this.store, required this.feedback});

  final Store store;
  final Feedback feedback;

  Widget _sticker(
    AppLocalizations l10n,
    Sticker sticker, {
    required bool open,
  }) {
    final picture = Image.asset(
      sticker.asset,
      excludeFromSemantics: true,
      // Only its shape, until it opens.
      color: open ? null : AppColors.inkDisabled,
    );
    return MergeSemantics(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.sm),
            child: AspectRatio(
              aspectRatio: 1,
              child: open
                  ? picture
                  : Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(opacity: AlbumTokens.locked, child: picture),
                        Icon(
                          Icons.lock,
                          color: AppColors.ink,
                          semanticLabel: l10n.skinLocked,
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            open
                ? l10n.stickerName(sticker.name)
                : l10n.stickerLocked(sticker.index + 1),
            textAlign: TextAlign.center,
            style: open
                ? AppText.label
                : AppText.caption.copyWith(color: AppColors.inkMuted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final open = stickersOf(store).length;
    return Scaffold(
      appBar: clayAppBar(
        context,
        title: l10n.album,
        backTooltip: l10n.backToShelf,
        reduceMotion: reduceMotionOf(context, store),
        feedback: feedback,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            spacing: Space.lg,
            children: [
              if (open < Sticker.values.length)
                Text(
                  l10n.albumHow,
                  textAlign: TextAlign.center,
                  style: AppText.body,
                ),
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = Space.sm;
                  final all = constraints.maxWidth + gap;
                  final least = MediaQuery.textScalerOf(context)
                      .scale(AlbumTokens.sticker);
                  final columns = math.max(
                    AlbumTokens.fewest,
                    all ~/ (least + gap),
                  );
                  return Wrap(
                    spacing: gap,
                    runSpacing: Space.lg,
                    children: [
                      for (final sticker in Sticker.values)
                        SizedBox(
                          // Rounded down, or the last one may not fit.
                          width: (all / columns - gap).floorToDouble(),
                          child: _sticker(
                            l10n,
                            sticker,
                            open: sticker.index < open,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
