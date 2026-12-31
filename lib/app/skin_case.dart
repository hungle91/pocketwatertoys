import 'package:material_ui/material_ui.dart';

import '../theme/decors.dart';
import '../theme/skins.dart';
import '../theme/tokens.dart';

/// The plastic of a toy that is not in play: [child] on a case in [skin], with
/// the print of [decor].
class CasePlastic extends StatelessWidget {
  const CasePlastic({
    super.key,
    required this.skin,
    required this.decor,
    required this.printScale,
    required this.size,
    required this.padding,
    required this.radius,
    this.shadow,
    required this.child,
  });

  final Skin skin;
  final Decor decor;
  final double printScale;
  final Size size;
  final double padding, radius;
  final List<BoxShadow>? shadow;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: size.width,
    height: size.height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: skin.caseColor,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadow,
    ),
    child: CustomPaint(
      painter: _Print(skin, decor, (canvas, size) {
        decor.paintCase(canvas, size, skin, scale: printScale);
        final box = Offset.zero & size;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            box,
            Radius.circular(radius),
          ).deflate(MouldTokens.edge / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = MouldTokens.edge
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.gloss.withValues(alpha: MouldTokens.edgeLight),
                AppColors.gloss.withValues(alpha: 0),
                AppColors.shade.withValues(alpha: MouldTokens.edgeDark),
              ],
            ).createShader(box),
        );
      }),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
  );
}

/// A small toy case in [skin], with room for a [mark] above its buttons.
class SkinCase extends StatelessWidget {
  const SkinCase(this.skin, {super.key, this.decor = Decor.plain, this.mark});

  final Skin skin;
  final Decor decor;
  final Widget? mark;

  @override
  Widget build(BuildContext context) => CasePlastic(
    skin: skin,
    decor: decor,
    printScale: DecorTokens.sheetScale,
    size: const Size(SkinSheetTokens.width, SkinSheetTokens.height),
    padding: Space.sm,
    radius: Radii.md,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox.square(dimension: SkinSheetTokens.mark, child: mark),
        SkinButtons(skin, decor: decor, size: SkinSheetTokens.button),
      ],
    ),
  );
}

class SkinButtons extends StatelessWidget {
  const SkinButtons(
    this.skin, {
    super.key,
    required this.decor,
    required this.size,
  });

  final Skin skin;
  final Decor decor;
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
          child: CustomPaint(
            painter: _Print(
              skin,
              decor,
              (canvas, size) => decor.paintButton(
                canvas,
                size.center(Offset.zero),
                size.width / 2,
                skin,
              ),
            ),
          ),
        ),
    ],
  );
}

class _Print extends CustomPainter {
  const _Print(this.skin, this.decor, this.print);

  final Skin skin;
  final Decor decor;
  final void Function(Canvas canvas, Size size) print;

  @override
  void paint(Canvas canvas, Size size) => print(canvas, size);

  @override
  bool shouldRepaint(_Print old) => old.skin != skin || old.decor != decor;
}
