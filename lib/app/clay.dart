import 'package:material_ui/material_ui.dart' hide Feedback;

import '../services/feedback.dart';
import '../theme/tokens.dart';

/// A surface of matte clay in [color]. Its border takes no room: only a
/// `Container` would add it to the padding. Without a [highlight] white text is
/// as readable all over it as on [color] itself.
BoxDecoration clayDecoration(
  Color color, {
  double radius = Radii.clay,
  Color? border,
  bool raised = true,
  bool highlight = true,
}) {
  Color light(double amount) => Color.lerp(color, AppColors.gloss, amount)!;
  return BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        light(highlight ? ClayTokens.light : 0),
        color,
        clayShade(color),
      ],
    ),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: border ?? clayBorder(color),
      width: ClayTokens.border,
    ),
    boxShadow: raised ? Shadows.clay : null,
  );
}

/// The border of a surface in [color].
Color clayBorder(Color color) =>
    Color.lerp(color, AppColors.gloss, ClayTokens.borderLight)!;

/// The darkest part of a surface in [color].
Color clayShade(Color color) =>
    Color.lerp(color, AppColors.shade, ClayTokens.dark)!;

/// Squeezes [child] while it is pressed; it bounces back, unless
/// [reduceMotion].
class ClaySquish extends StatelessWidget {
  const ClaySquish({
    super.key,
    required this.pressed,
    required this.reduceMotion,
    required this.child,
  });

  final bool pressed, reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final (duration, curve) = pressed || reduceMotion
        ? Motion.fast
        : Motion.pop;
    return AnimatedScale(
      scale: pressed ? ToyCaseTokens.pressedScale : 1,
      duration: duration,
      curve: curve,
      child: child,
    );
  }
}

/// A card that is one button. Whoever uses it says so to screen readers.
class ClayCard extends StatefulWidget {
  const ClayCard({
    super.key,
    required this.color,
    required this.reduceMotion,
    required this.onTap,
    required this.child,
  });

  final Color color;
  final bool reduceMotion;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<ClayCard> createState() => _ClayCardState();
}

class _ClayCardState extends State<ClayCard> {
  bool _pressed = false;

  void _press(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => _press(true),
    onTapUp: (_) => _press(false),
    onTapCancel: () => _press(false),
    onTap: widget.onTap,
    child: ClaySquish(
      pressed: _pressed,
      reduceMotion: widget.reduceMotion,
      child: DecoratedBox(
        decoration: clayDecoration(widget.color, raised: !_pressed),
        child: widget.child,
      ),
    ),
  );
}

/// A button of clay in [color] with a label in [onColor]. An `OutlinedButton`
/// needs `Clip.none`, or it cuts off the shadow.
ButtonStyle clayButton(
  Color color,
  Color onColor, {
  required bool Function(BuildContext context) reduceMotion,
}) =>
    FilledButton.styleFrom(
      minimumSize: const Size(0, ButtonTokens.height),
      textStyle: AppText.label,
      foregroundColor: onColor,
      disabledForegroundColor: AppColors.inkDisabled,
      // The clay is drawn below, so that it is squeezed with the label.
      backgroundColor: AppColors.clear,
      disabledBackgroundColor: AppColors.clear,
      elevation: 0,
    ).copyWith(
      side: const WidgetStatePropertyAll(BorderSide.none),
      overlayColor: const WidgetStatePropertyAll(AppColors.clear),
      backgroundBuilder: (context, states, child) {
        if (states.contains(WidgetState.disabled)) {
          return DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.inkDisabled.withValues(
                alpha: ButtonTokens.disabledFill,
              ),
              borderRadius: BorderRadius.circular(Radii.full),
            ),
            child: child,
          );
        }
        final pressed = states.contains(WidgetState.pressed);
        final focused = states.contains(WidgetState.focused);
        final active = pressed || states.contains(WidgetState.hovered);
        return ClaySquish(
          pressed: pressed,
          reduceMotion: reduceMotion(context),
          child: DecoratedBox(
            decoration: clayDecoration(
              active
                  ? Color.lerp(color, AppColors.shade, ClayTokens.activeDark)!
                  : color,
              radius: Radii.full,
              border: focused ? AppColors.ink : null,
              raised: !pressed,
            ),
            child: child,
          ),
        );
      },
    );

/// A round button of clay with an [icon], for the places outside a toy.
class ClayIconButton extends StatelessWidget {
  const ClayIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.reduceMotion,
    this.color = AppColors.card,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool reduceMotion;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    widthFactor: 1,
    heightFactor: 1,
    child: IconButton(
      tooltip: tooltip,
      icon: Icon(icon),
      style: clayButton(color, AppColors.ink, reduceMotion: (_) => reduceMotion)
          .copyWith(
            minimumSize: const WidgetStatePropertyAll(
              Size.square(ClayTokens.iconButton),
            ),
          ),
      onPressed: onPressed,
    ),
  );
}

/// The bar at the top of a page, with a button that leads back.
AppBar clayAppBar(
  BuildContext context, {
  required String title,
  required String backTooltip,
  required bool reduceMotion,
  required Feedback feedback,
}) => AppBar(
  // The shadow of the button.
  clipBehavior: Clip.none,
  backgroundColor: AppColors.wall,
  leading: ClayIconButton(
    tooltip: backTooltip,
    icon: Icons.arrow_back,
    reduceMotion: reduceMotion,
    onPressed: () {
      feedback.tap();
      Navigator.of(context).pop();
    },
  ),
  title: Text(title, style: AppText.title),
);

/// A white slab of clay below a group of controls.
class ClayPanel extends StatelessWidget {
  const ClayPanel({super.key, required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: clayDecoration(AppColors.card, radius: Radii.lg),
    // The rows of a list draw their touches on it.
    child: Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(Radii.lg),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}
