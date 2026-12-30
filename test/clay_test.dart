import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocketwatertoys/app/clay.dart';
import 'package:pocketwatertoys/theme/tokens.dart';

void main() {
  test('text is readable on the darkest part of the clay', () {
    double contrast(Color a, Color b) {
      final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
      return math.max(x / y, y / x);
    }

    for (final (text, surface) in [
      (AppColors.ink, AppColors.cardPeach),
      (AppColors.ink, AppColors.cardLilac),
      (AppColors.action, AppColors.cardSky),
      (AppColors.ink, AppColors.card),
      (AppColors.inkMuted, AppColors.card),
      (AppColors.success, AppColors.card),
    ]) {
      expect(
        contrast(text, clayShade(surface)),
        greaterThanOrEqualTo(4.5),
        reason: '$text on $surface',
      );
    }
    // White is hardest to read on the lightest part.
    final light = clayDecoration(AppColors.action).gradient!.colors.first;
    expect(contrast(AppColors.onAction, light), greaterThanOrEqualTo(4.5));
    for (final hint in [AppColors.action, AppColors.success]) {
      final colors = clayDecoration(hint, highlight: false).gradient!.colors;
      for (final color in colors) {
        expect(contrast(AppColors.card, color), greaterThanOrEqualTo(4.5));
      }
    }
    final active = Color.lerp(
      AppColors.cardSky,
      AppColors.shade,
      ClayTokens.activeDark,
    )!;
    expect(
      contrast(AppColors.action, clayShade(active)),
      greaterThanOrEqualTo(4.5),
    );
  });

  for (final reduceMotion in [false, true]) {
    testWidgets('a card is squeezed while it is pressed, and bounces back only '
        'with motion (reduced: $reduceMotion)', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        Center(
          child: ClayCard(
            color: AppColors.cardPeach,
            reduceMotion: reduceMotion,
            onTap: () => taps++,
            child: const SizedBox(width: 200, height: touchMin),
          ),
        ),
      );
      double scale() => tester
          .widget<ScaleTransition>(find.byType(ScaleTransition))
          .scale
          .value;
      final touch = await tester.startGesture(
        tester.getCenter(find.byType(ClayCard)),
      );
      await tester.pumpAndSettle(const Duration(milliseconds: 10));
      expect(scale(), ToyCaseTokens.pressedScale);

      await touch.up();
      var most = 0.0;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        most = math.max(most, scale());
      }
      expect(taps, 1);
      expect(scale(), 1);
      expect(most, reduceMotion ? 1 : greaterThan(1));
    });
  }
}
