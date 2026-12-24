import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/store.dart';
import '../theme/tokens.dart';

/// A finished round next to the records, which already include it.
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

/// Floats over the tank when the round is done.
class ResultCard extends StatelessWidget {
  const ResultCard(
    this.result, {
    super.key,
    required this.onAgain,
    required this.onShelf,
  });

  final RoundResult result;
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
            Text(
              l10n.resultTitle,
              textAlign: TextAlign.center,
              style: AppText.title,
            ),
            const SizedBox(height: Space.xs),
            Text(
              l10n.resultStats(result.seconds, result.presses),
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(fontFeatures: _digits),
            ),
            const SizedBox(height: Space.sm),
            _best(
              l10n.resultBestSeconds(result.bestSeconds),
              result.newBestSeconds ? l10n.newRecord : null,
            ),
            const SizedBox(height: Space.xs),
            _best(
              l10n.resultBestPresses(result.bestPresses),
              result.newBestPresses ? l10n.newRecord : null,
            ),
            const SizedBox(height: Space.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: Space.md,
              children: [
                FilledButton(onPressed: onAgain, child: Text(l10n.playAgain)),
                OutlinedButton(onPressed: onShelf, child: Text(l10n.toShelf)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
