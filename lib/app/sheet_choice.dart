import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Feedback;

import '../l10n/app_localizations.dart';
import '../services/feedback.dart';
import '../services/store.dart';
import '../theme/tokens.dart';
import 'milestones.dart';

/// The looks of one tab of the sheet in a row that scrolls. It starts with
/// number [picked] in the middle, and keeps its place under [storageKey] while
/// another tab is looked at.
class ChoiceRow extends StatefulWidget {
  const ChoiceRow({
    super.key,
    required this.storageKey,
    required this.picked,
    required this.choices,
  });

  final Object storageKey;
  final int picked;
  final List<Widget> choices;

  @override
  State<ChoiceRow> createState() => _ChoiceRowState();
}

class _ChoiceRowState extends State<ChoiceRow> {
  ScrollController? _scroll;

  /// Where the row started when it was first seen, or else [offset]. The scroll
  /// view itself remembers only a place it was dragged to, and another look may
  /// have been picked since.
  double _start(double offset) {
    final storage = PageStorage.of(context), id = ('start', widget.storageKey);
    final start = storage.readState(context, identifier: id) as double?;
    if (start == null) storage.writeState(context, offset, identifier: id);
    return start ?? offset;
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final ChoiceRow(:storageKey, :picked, :choices) = widget;
      final all = constraints.maxWidth;
      final fit =
          all / MediaQuery.textScalerOf(context).scale(SkinSheetTokens.choice);
      // All of them, or some and half of the next, to show that there are more.
      final shown = fit >= choices.length
          ? choices.length
          : math.max(1, (fit - 0.5).floor()) + 0.5;
      final width = all / shown;
      return SingleChildScrollView(
        key: PageStorageKey(storageKey),
        controller: _scroll ??= ScrollController(
          initialScrollOffset: _start(
            ((picked + 0.5) * width - all / 2).clamp(
              0,
              math.max(0, choices.length * width - all),
            ),
          ),
        ),
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final choice in choices) SizedBox(width: width, child: choice),
          ],
        ),
      );
    },
  );
}

/// The looks of one kind that milestones open, in a row on the sheet of a toy.
/// Locked ones say what is missing on [day].
class MilestoneChoices<T> extends StatelessWidget {
  const MilestoneChoices({
    super.key,
    required this.values,
    required this.milestones,
    required this.picked,
    required this.nameOf,
    required this.pictureOf,
    required this.onPick,
    required this.store,
    required this.feedback,
    required this.day,
  });

  final List<T> values;

  /// What opens each of [values]. One without a milestone is always open.
  final Map<T, Milestone> milestones;
  final T picked;
  final String Function(T value) nameOf;
  final Widget Function(T value, Widget? mark) pictureOf;
  final ValueChanged<T> onPick;
  final Store store;
  final Feedback feedback;
  final int day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ChoiceRow(
      storageKey: T,
      picked: values.indexOf(picked),
      choices: [
        for (final value in values)
          switch (milestones[value]) {
            final milestone? when !milestone.isReached(store) => _choice(
              value,
              missing: milestone.leftText(l10n, store, day),
            ),
            _ => _choice(value),
          },
      ],
    );
  }

  Widget _choice(T value, {String? missing}) => SheetChoice(
    name: nameOf(value),
    selected: value == picked,
    locked: missing != null,
    onTap: () {
      if (missing != null) return feedback.locked();
      feedback.tap();
      onPick(value);
    },
    picture: (mark) => pictureOf(value, mark),
    note: missing == null ? null : ChoiceNote(missing),
  );
}

/// A skin, a backdrop or a decor on the sheet of a toy: a small picture of it, its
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
