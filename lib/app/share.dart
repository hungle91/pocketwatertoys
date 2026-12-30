import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/extensions.dart';
import 'package:material_ui/material_ui.dart';

import '../game/challenges.dart';
import '../game/daily.dart';
import '../game/tank_config.dart';
import '../game/tank_game.dart';
import '../l10n/app_localizations.dart';
import '../theme/tokens.dart';
import 'challenges.dart';
import 'result.dart';

/// The home page of the website, on every picture.
const _site = 'pocketwatertoys.xocami.com';

/// Opens the share sheet of the phone with a picture. An iPad points the sheet
/// at [origin].
typedef ShareImage = Future<void> Function(Uint8List png, Rect origin);

/// What the picture of a round says above the toy, from the top. [day] and
/// [streak] belong to a daily tank, without [streak] when its day has gone by,
/// and the stars to a challenge. [lab] is for a tank of Tank Lab.
List<(String, TextStyle)> shareLines(
  AppLocalizations l10n,
  MaterialLocalizations dates,
  Toy toy,
  RoundResult result, {
  int? day,
  int? streak,
  (Challenge, int stars)? challenge,
  bool lab = false,
}) {
  final (what, more) = switch ((day, challenge)) {
    (final day?, _) => (
      dates.formatCompactDate(dateOf(day)),
      streak == null ? null : l10n.streak(streak),
    ),
    (_, (final challenge, final stars)) => (
      l10n.challengeNumber(challengesOf(toy).indexOf(challenge) + 1),
      '${ruleName(l10n, challenge.rule).$1} · '
          '${'★' * stars}${'☆' * (Challenge.maxStars - stars)}',
    ),
    _ when lab => (l10n.tankLab, null),
    _ => (
      result.newBestSeconds || result.newBestPresses ? l10n.newRecord : null,
      null,
    ),
  };
  final name = switch (toy) {
    Toy.rings => l10n.toyRings,
    Toy.hoops => l10n.toyHoops,
    Toy.fishing => l10n.toyFishing,
    Toy.coins => l10n.toyCoins,
  };
  return [
    (l10n.appTitle, AppText.display),
    ([name, ?what].join(' · '), AppText.heading),
    if (more != null) (more, AppText.label),
    (l10n.resultStats(result.seconds, result.presses), AppText.body),
  ];
}

/// A PNG with [lines] over the toy of [game] as it is now, in the colour of
/// its case. The game is drawn before this returns, so it may close after.
Future<Uint8List> drawShareImage(
  BuildContext context,
  TankGame game,
  List<(String, TextStyle)> lines,
) async {
  const width = SharePictureTokens.width, height = SharePictureTokens.height;
  const scale = SharePictureTokens.scale;
  // Not DefaultTextStyle: [context] may be above the Material of its screen.
  final base = Theme.of(context).textTheme.bodyMedium!;
  final direction = Directionality.of(context);
  final locale = Localizations.localeOf(context);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(scale)
    ..drawColor(game.skin.caseColor, BlendMode.src);

  TextPainter lay(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: base.merge(style)),
    textAlign: TextAlign.center,
    textDirection: direction,
    locale: locale,
  )..layout(maxWidth: width - 2 * Space.lg);

  void paint(TextPainter text, double y) {
    text
      ..paint(canvas, Offset((width - text.width) / 2, y))
      ..dispose();
  }

  var top = Space.xl;
  for (final (text, style) in lines) {
    final line = lay(text, style);
    final below = top + line.height + Space.xs;
    paint(line, top);
    top = below;
  }
  final site = lay(_site, AppText.label);
  final bottom = height - Space.lg - site.height;
  paint(site, bottom);

  // The toy as on the screen, as large as the room between allows.
  final toy = game.size.toSize();
  final room = Rect.fromLTRB(0, top + Space.sm, width, bottom - Space.sm);
  final fit = math.min(room.width / toy.width, room.height / toy.height);
  canvas.translate(0, room.top);
  // From side to side: the print of the toy alone would end in hard edges.
  game.decor.paintCase(
    canvas,
    Size(width, toy.height * fit),
    game.skin,
    scale: fit,
    fade: DecorTokens.fade * fit,
  );
  canvas
    ..translate(room.center.dx - toy.width * fit / 2, 0)
    ..scale(fit);
  game.renderToy(canvas);

  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (width * scale).round(),
    (height * scale).round(),
  );
  picture.dispose();
  try {
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
