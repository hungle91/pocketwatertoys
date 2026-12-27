import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/tokens.dart';

/// A skin or a backdrop on the sheet of a toy: a small picture of it, its
/// [name], and below that what is still missing, or nothing.
class SheetChoice extends StatelessWidget {
  const SheetChoice({
    super.key,
    required this.name,
    required this.selected,
    required this.locked,
    required this.onTap,
    required this.picture,
    this.note,
  });

  final String name;
  final bool selected, locked;
  final VoidCallback onTap;

  /// Draws the picture, with room for a mark at its top.
  final Widget Function(Widget? mark) picture;
  final Widget? note;

  @override
  Widget build(BuildContext context) => MergeSemantics(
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
              child: picture(
                selected || locked
                    ? DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.card,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          locked ? Icons.lock : Icons.check,
                          size: SkinSheetTokens.markIcon,
                          color: locked ? AppColors.ink : AppColors.action,
                          semanticLabel: locked
                              ? AppLocalizations.of(context).skinLocked
                              : null,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: Space.xs),
            Text(name, textAlign: TextAlign.center, style: AppText.label),
            ?note,
          ],
        ),
      ),
    ),
  );
}

/// What is missing or left, below the name of a choice.
class ChoiceNote extends StatelessWidget {
  const ChoiceNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppText.caption.copyWith(color: AppColors.inkMuted),
  );
}
