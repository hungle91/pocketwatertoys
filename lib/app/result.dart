import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../theme/skins.dart';
import '../theme/tokens.dart';
import 'skins.dart';

/// A finished round next to the best values, which already include it.
typedef RoundResult = ({
  double seconds,
  int presses,
  double bestSeconds,
  int bestPresses,
  bool newBestSeconds,
  bool newBestPresses,
});

/// Compares a finished round with the records under [key] and returns the
/// records to store. The first round has nothing to beat, so it is not a new
/// record.
(Records, RoundResult) compareWithRecords(
  Records records,
  String key, {
  required double seconds,
  required int presses,
}) {
  // As shown on the card, so that "42.3" cannot beat "42.3".
  final shown = (seconds * 10).round() / 10;
  final oldSeconds = records.bestSeconds[key];
  final oldPresses = records.bestPresses[key];
  final bestSeconds = math.min(shown, oldSeconds ?? shown);
  final bestPresses = math.min(presses, oldPresses ?? presses);
  return (
    records.copyWith(
      bestSeconds: {...records.bestSeconds, key: bestSeconds},
      bestPresses: {...records.bestPresses, key: bestPresses},
    ),
    (
      seconds: shown,
      presses: presses,
      bestSeconds: bestSeconds,
      bestPresses: bestPresses,
      newBestSeconds: oldSeconds != null && shown < oldSeconds,
      newBestPresses: oldPresses != null && presses < oldPresses,
    ),
  );
}

class ResultCard extends StatelessWidget {
  const ResultCard(
    this.result, {
    super.key,
    this.streak,
    this.openedSkin,
    required this.onAgain,
    required this.onShelf,
  });

  final RoundResult result;

  /// Shown in place of the records, which a daily tank does not have.
  final int? streak;
  final Skin? openedSkin;
  final VoidCallback onAgain, onShelf;

  static const _digits = [FontFeature.tabularFigures()];

  Widget _best(String text, String? badge) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: Space.sm,
    children: [
      Text(
        text,
        style: AppText.caption.copyWith(
          color: AppColors.inkMuted,
          fontFeatures: _digits,
        ),
      ),
      if (badge != null)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.sm),
          decoration: BoxDecoration(
            color: AppColors.success,
            borderRadius: BorderRadius.circular(Radii.full),
          ),
          child: Text(
            badge,
            style: AppText.caption.copyWith(color: AppColors.card),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DoneCard(
      title: l10n.resultTitle,
      details: [
        const SizedBox(height: Space.xs),
        Text(
          l10n.resultStats(result.seconds, result.presses),
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(fontFeatures: _digits),
        ),
        const SizedBox(height: Space.sm),
        if (streak case final streak?)
          Text(
            l10n.streak(streak),
            textAlign: TextAlign.center,
            style: AppText.label,
          )
        else ...[
          _best(
            l10n.resultBestSeconds(result.bestSeconds),
            result.newBestSeconds ? l10n.newRecord : null,
          ),
          const SizedBox(height: Space.xs),
          _best(
            l10n.resultBestPresses(result.bestPresses),
            result.newBestPresses ? l10n.newRecord : null,
          ),
        ],
        if (openedSkin case final skin?) ...[
          const SizedBox(height: Space.sm),
          Text(
            l10n.skinOpened(skinName(l10n, skin)),
            textAlign: TextAlign.center,
            style: AppText.label,
          ),
        ],
      ],
      playLabel: l10n.playAgain,
      onPlay: onAgain,
      onShelf: onShelf,
    );
  }
}

/// Floats over the tank when there is nothing left to do in it.
class DoneCard extends StatelessWidget {
  const DoneCard({
    super.key,
    required this.title,
    this.details = const [],
    required this.playLabel,
    required this.onPlay,
    required this.onShelf,
  });

  final String title, playLabel;
  final List<Widget> details;
  final VoidCallback onPlay, onShelf;

  @override
  Widget build(BuildContext context) {
    final (duration, curve) = Motion.base;
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: duration,
      curve: curve,
      builder: (_, opacity, card) => Opacity(opacity: opacity, child: card),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: Space.lg),
        padding: const EdgeInsets.all(Space.xl),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(Radii.lg),
          boxShadow: Shadows.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, textAlign: TextAlign.center, style: AppText.title),
            ...details,
            const SizedBox(height: Space.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Space.md,
              children: [
                FilledButton(onPressed: onPlay, child: Text(playLabel)),
                OutlinedButton(
                  onPressed: onShelf,
                  child: Text(AppLocalizations.of(context).toShelf),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
