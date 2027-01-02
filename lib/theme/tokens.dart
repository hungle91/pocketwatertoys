import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

// Raw values. Everything outside this file uses the semantic classes below.
const _brown800 = Color(0xFF4A3424);
const _brown600 = Color(0xFF6F5340);
const _brown400 = Color(0xFFA89684);
const _wood500 = Color(0xFFB07A4B);
const _cream100 = Color(0xFFF6E7CE);
const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);
const _water100 = Color(0xFFD9F5FB);
const _water300 = Color(0xFF9BE0F2);
const _water500 = Color(0xFF5CC3E6);
const _slate400 = Color(0xFF8595A4);
const _slate600 = Color(0xFF4B5A68);
const _ice50 = Color(0xFFF4FBFD);
const _red600 = Color(0xFFD92B3A);
const _purple600 = Color(0xFF6B3FD4);
const _green700 = Color(0xFF0B7F4A);
const _orange700 = Color(0xFFC2460E);
const _blue700 = Color(0xFF1F4FD8);
const _pink700 = Color(0xFFC2247A);
const _danger700 = Color(0xFFB3261E);
const _gold300 = Color(0xFFFFD76A);
const _silver200 = Color(0xFFD5DCE3);
const _bronze300 = Color(0xFFE5A571);
const _peach100 = Color(0xFFFFDCCB);
const _lilac100 = Color(0xFFE6DEFB);
const _sky100 = Color(0xFFDCE8FF);

abstract final class AppColors {
  static const wall = _cream100;
  static const card = _white;

  /// Pastel clay. Text on it is [ink]; [action] only on [cardSky].
  static const cardPeach = _peach100;
  static const cardLilac = _lilac100;
  static const cardSky = _sky100;
  static const ink = _brown800;
  static const inkMuted = _brown600;
  static const inkDisabled = _brown400;
  static const action = _blue700;
  static const onAction = _white;
  static const danger = _danger700;
  static const success = _green700;
  static const pro = _gold300;

  /// Gold, silver and bronze, in the order of `Medal`.
  static const medals = [_gold300, _silver200, _bronze300];
  static const medalRibbon = _red600;
  static const shelfBoard = _wood500;

  /// Lets the wall image behind the shelf show through.
  static const clear = Color(0x00000000);

  static const water = [_water100, _water300, _water500];
  static const waterStops = [0.0, 0.55, 1.0];
  static const tankFloor = _ice50;
  static const nozzle = _slate600;
  static const nozzleLip = _slate400;
  static const target = _white;
  static const pieces = [
    _red600,
    _purple600,
    _green700,
    _orange700,
    _blue700,
    _pink700,
  ];
  static const pieceOutline = _brown800;
  static const pieceSymbol = _white;

  /// Around a target that a hint points at, and behind one that a piece is in
  /// place on.
  static const targetGlow = _gold300;

  /// Darkens the far side of a ring, a rim or the dome of a pump.
  static const shade = _black;

  /// Highlight on glossy plastic; the caller sets the opacity.
  static const gloss = _white;
  static const tankFrame = Color(0x33000000);
  static const glassShine = Color(0x2EFFFFFF);
  static const bubble = Color(0x40FFFFFF);
  static const bubbleRim = Color(0xCCFFFFFF);
  static const ballGloss = Color(0x99FFFFFF);
}

/// Colours of the skins assembled in `skins.dart`.
abstract final class SkinColors {
  static const sunnyCase = Color(0xFFFFC93C);
  static const sunnyButton = Color(0xFFF2545B);
  static const sunnyRim = Color(0xFFA2383D);
  static const bubblegumCase = Color(0xFFFF7EA8);
  static const bubblegumButton = Color(0xFF3D7DFF);
  static const bubblegumRim = Color(0xFF28519E);
  static const mintCase = Color(0xFF7ED6C1);
  static const mintButton = Color(0xFFFF9F43);
  static const mintRim = Color(0xFF8A3209);
  static const skyCase = Color(0xFF8CC9FF);
  static const skyButton = Color(0xFFFFE066);
  static const skyRim = Color(0xFF1F5A8C);
  static const grapeCase = Color(0xFFB39DFF);
  static const grapeButton = Color(0xFFFFD23F);
  static const grapeRim = Color(0xFF5B3FB8);
  static const limeCase = Color(0xFFB4E24C);
  static const limeButton = Color(0xFF9B6BFF);
  static const limeRim = Color(0xFF5B3FB8);
  static const tangerineCase = Color(0xFFFF9F5A);
  static const tangerineButton = Color(0xFF12A594);
  static const tangerineRim = Color(0xFF0B5A53);
}

abstract final class SkinTokens {
  /// How long a borrowed Pro skin can be worn.
  static const loan = Duration(hours: 24);
}

/// The prints of the decors in `decors.dart`. Lengths are dp on the play screen.
abstract final class DecorTokens {
  /// How much white a print has over the case and over a pump. Never less than
  /// the plastic itself: a darker print makes ink hard to read.
  static const caseLight = 0.38, buttonLight = 0.34;

  /// How much black it has over a piece, whose symbol is white.
  static const pieceDark = 0.24;

  static const dot = 4.2, dotStep = 26.0, firstDot = Offset(6, 8);
  static const star = 8.0, starStep = 38.0, firstStar = Offset(8, 12);
  static const stripe = 15.0;
  static const waveLength = 44.0, waveHigh = 9.0;
  static const waveThick = 7.0, waveStep = 24.0;
  static const crown = 9.0, crownGem = 0.5, crownStep = 44.0;
  static const firstCrown = Offset(10, 14);

  /// The print of a skin: half the size of its large shape, the small one as a
  /// share of it, and how far each is turned.
  static const motif = 15.0, motifSmall = 0.62, motifTurn = 0.22;
  static const motifStep = 58.0, motifTop = 20.0;

  /// Where the print fades into plain plastic: below the play bar, above the
  /// safe area, and above and below the toy of a shared picture.
  static const fade = 40.0;

  /// The prints on the toys of the shelf and of the sheet are smaller.
  static const shelfScale = 0.55, sheetScale = 0.42;
}

abstract final class SessionTokens {
  /// Out of the foreground for this long, the app comes back in a new session.
  static const away = Duration(minutes: 30);
}

abstract final class BillingTokens {
  /// A store that takes longer has not answered.
  static const answerWithin = Duration(seconds: 10);
}

abstract final class AdTokens {
  /// An ad or consent call that takes longer has failed.
  static const answerWithin = Duration(seconds: 10);

  /// From a full-screen ad, and from the start of a session, to the next
  /// interstitial.
  static const interstitialGap = Duration(minutes: 3);

  /// A loaded full-screen ad is too old to show after this long.
  static const freshFor = Duration(hours: 1);

  /// The banner. Its slot keeps the height while none is loaded.
  static const bannerWidth = 320.0, bannerHeight = 50.0;
}

abstract final class NoticeTokens {
  static const shown = Duration(seconds: 4);
}

abstract final class AppText {
  static const display = TextStyle(
    fontSize: 30,
    height: 36 / 30,
    fontWeight: FontWeight.w900,
    color: AppColors.ink,
  );
  static const title = TextStyle(
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const heading = TextStyle(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );
  static const label = TextStyle(
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
  );
  static const caption = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: AppColors.ink,
  );
}

abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 40.0;
}

abstract final class Radii {
  static const sm = 4.0;
  static const md = 14.0;
  static const clay = 20.0;
  static const lg = 24.0;
  static const full = 999.0;
}

abstract final class Shadows {
  static const sm = [
    BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3)),
  ];
  static const md = [
    BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 6)),
  ];

  /// Light from the top left.
  static const clay = [
    BoxShadow(color: Color(0x99FFFFFF), blurRadius: 6, offset: Offset(-2, -2)),
    BoxShadow(color: Color(0x404A3424), blurRadius: 10, offset: Offset(4, 6)),
  ];

  /// Above a sheet that stands on the lower edge of the screen.
  static const claySheet = [
    BoxShadow(color: Color(0x404A3424), blurRadius: 12, offset: Offset(0, -3)),
  ];
}

/// Smallest side of any touch target.
const touchMin = 48.0;

abstract final class Motion {
  static const fast = (Duration(milliseconds: 120), Curves.easeOut);
  static const base = (Duration(milliseconds: 220), Curves.easeOutCubic);
  static const slow = (Duration(milliseconds: 400), Curves.easeInOut);
  static const pop = (Duration(milliseconds: 300), Curves.easeOutBack);

  /// How long the bubbles after the last piece have the tank to themselves,
  /// before the result card comes.
  static const finale = Duration(milliseconds: 800);

  /// How long a target shakes after a near miss.
  static const shake = Duration(milliseconds: 300);

  /// From one line of the result card to the next.
  static const line = Duration(milliseconds: 120);
}

abstract final class Sounds {
  /// Ends a running sound without a click.
  static const fadeOut = Duration(milliseconds: 20);

  /// How much higher a score sounds at the end of a round than at its start.
  static const scoreRise = 2.0;
}

/// Vibrations as (steps in ms, strength of each step from 0 to 255). Steps
/// alternate between off and on, which is all a phone without strength control
/// can play.
abstract final class Haptics {
  /// Strength of a held pump, from the weakest to the full jet. Kept low so
  /// that a scored piece stands out.
  static const pumpMin = 30, pumpMax = 100;

  /// Length of one beat of a held pump, and the seconds from beat to beat.
  /// Beats overlap a little, so that a late frame leaves no gap.
  static const pumpBeatMs = 120, pumpBeatEvery = 0.1;

  /// A press on a phone without strength control.
  static const pumpPress = ([0, 30], [0, 255]);
  static const pumpEmpty = ([0, 30], [0, 120]);
  static const score = ([0, 40], [0, 170]);
  static const done = ([0, 80, 80, 80], [0, 255, 0, 255]);
  static const tap = ([0, 15], [0, 60]);
  static const locked = ([0, 20, 60, 20], [0, 90, 0, 90]);
}

abstract final class ShelfTokens {
  static const boardHeight = 28.0;
}

abstract final class ToyCaseTokens {
  /// The most a toy takes of the shelf, with its buttons below the board.
  static const cell = 152.0;
  static const width = 128.0;
  static const height = 176.0;
  static const icon = 46.0;
  static const iconOutline = 2.5;
  static const button = 22.0;
  static const pressedScale = 0.96;
}

/// What marks the daily tank on the shelf and in the play bar.
abstract final class DailyTokens {
  static const icon = 16.0;
}

/// The stars of a round, and the page that lists the challenges.
abstract final class ChallengeTokens {
  static const star = 16.0;
  static const ruleIcon = 24.0;

  /// The star and the mark of a line on the result card.
  static const lineIcon = 20.0;

  /// Next to the presses in the play bar.
  static const pressIcon = 16.0;

  /// Challenges in a row.
  static const columns = 3;
}

/// The album of stickers.
abstract final class AlbumTokens {
  /// The least width of a sticker, at the normal text size: no name is broken.
  /// There are as many in a row as fit, but never fewer than [fewest].
  static const sticker = 96.0;
  static const fewest = 2;

  /// How much of the shape of a sticker is seen before it opens.
  static const locked = 0.45;
}

/// A medal. Its parts are shares of [bar], [line] or [shelf], which is how wide
/// it is.
abstract final class MedalTokens {
  static const bar = 20.0, line = 28.0, shelf = 36.0;
  static const height = 1.3;
  static const outline = 0.07;

  /// How far the two ends of the ribbon stand from the middle, and how wide
  /// each one is.
  static const ribbonOut = 0.22, ribbonWidth = 0.3;

  /// The line inside the edge, and how high the number is.
  static const rim = 0.78, number = 0.62;
}

abstract final class SkinSheetTokens {
  static const width = 56.0;
  static const height = 64.0;
  static const button = 14.0;
  static const mark = 24.0;
  static const markIcon = 16.0;

  /// The least width of a skin, a backdrop or a decor in its row, at the normal
  /// text size: the longest name is not broken. When not all of them fit, the
  /// row scrolls.
  static const choice = 92.0;

  /// Around the skin in use, and its distance to the case.
  static const border = 3.0;

  /// The most that the text of the two tabs grows with the setting of the phone.
  static const tabTextScale = 1.4;
}

abstract final class ProTokens {
  /// Turns in the buy button while the price loads, and in the borrow button
  /// while its ad does.
  static const spinner = 16.0;
  static const spinnerWidth = 2.0;
}

/// Matte clay: cards and buttons, not the toys.
abstract final class ClayTokens {
  static const border = 3.0;

  /// How much white the border has over the surface, and the surface at its top
  /// left; how much black the surface has at its bottom right.
  static const borderLight = 0.45, light = 0.18, dark = 0.05;

  /// How much black a button has while it is pressed or hovered. More makes the
  /// label of the pale button hard to read.
  static const activeDark = 0.03;

  /// A round button as it is seen; its touch target is [touchMin].
  static const iconButton = 40.0;
}

abstract final class ButtonTokens {
  static const height = 48.0;

  /// How much of `inkDisabled` fills a button that cannot be pressed.
  static const disabledFill = 0.2;
}

abstract final class LabTokens {
  /// The way in, on the corner of a toy.
  static const buttonIcon = 20.0;
  static const buttonPadding = 6.0;

  /// Keeps the minus and the plus in place while a number changes.
  static const countWidth = 40.0;
}

abstract final class PlayBarTokens {
  static const height = 48.0;

  /// How long starting over can be undone.
  static const undoFor = Duration(seconds: 5);
}

/// The picture of a finished round. It is laid out in dp, so that it uses the
/// text styles above, and drawn [scale] times as large.
abstract final class SharePictureTokens {
  static const width = 360.0, height = 640.0;
  static const scale = 3.0;
}

abstract final class PumpPanelTokens {
  static const minHeight = 130.0;
  static const heightFraction = 0.2;
}

/// The dome of a pump and its base. Lengths are shares of the radius of the
/// pump. [shadow], [shade], [glossRaised] and [glossSunk] are opacities.
abstract final class PumpButtonTokens {
  static const base = 1.08;
  static const baseDrop = 0.05;
  static const dome = 0.88;

  /// How far the dome is below the middle of the pump.
  static const raised = -0.05;
  static const sunk = 0.08;

  static const outline = 0.045;
  static const shadow = 0.35;
  static const shadowDrop = 0.16;

  /// On a dome with the radius 1, with the light from the upper left.
  static const light = Offset(-0.3, -0.35);
  static const shadeRadius = 1.45;
  static const shadeFrom = 0.55;
  static const shade = 0.4;
  static const gloss = Rect.fromLTRB(-0.45, -0.86, 0.45, -0.36);
  static const glossAngle = -0.6;
  static const glossRaised = 0.75;
  static const glossSunk = 0.25;
}

/// What is moulded into the case: the frame around the tank, the plate below it
/// and a well around each pump. Lengths are dp, the others opacities.
abstract final class MouldTokens {
  static const frame = 5.0, frameLight = 0.55, frameDark = 0.16;
  static const shadow = 0.22, shadowBlur = 2.0, shadowDrop = 2.0;
  static const edge = 2.0, edgeLight = 0.7, edgeDark = 0.12;
  static const plateInset = 4.0, plateRadius = 34.0, plateLight = 0.3;

  /// A share of the radius of the pump.
  static const well = 1.23;
  static const wellLight = 0.6;
}

/// Looks of the tank only; physical sizes live in `game/tank_config.dart`.
/// Metres of the physics world, except the names ending in Dp.
abstract final class TankTokens {
  /// How far along x each corner of the drawn floor is rounded, to each side.
  /// Only the look: the physics keeps the corners, a few hundredths above or
  /// below.
  static const floorRound = 0.55;

  /// A nozzle is a pipe with a lip: half their widths and that of the hole, how
  /// high the mouth and the foot are (the foot is in the floor), how high the
  /// lip is, and how flat the mouth looks.
  static const nozzlePipeHalf = 0.13;
  static const nozzleLipHalf = 0.2;
  static const nozzleHoleHalf = 0.104;
  static const nozzleTop = 0.48;
  static const nozzleFoot = 0.12;
  static const nozzleLipHeight = 0.1;
  static const nozzleTilt = 0.32;

  /// The highlight on a pipe and on its lip: how far left of the middle and how
  /// wide, as shares of half the width of that part, and how far from its ends.
  static const nozzleGlossX = 0.5;
  static const nozzleGlossWidth = 0.3;
  static const nozzleGlossGap = 0.02;

  static const glassRadius = 0.35;
  static const outlineWidth = 0.035;
  static const outlineMinDp = 1.5;

  /// The symbols along the near side of a ring: how many, the angle from one to
  /// the next, and half their size as a share of half the coloured band.
  static const ringSymbols = 3;
  static const ringSymbolAngle = 0.62;
  static const ringSymbolSize = 0.92;

  /// Half the size of the symbol on a ball.
  static const ballSymbol = 0.145;

  /// The highlight of a ball, clear of its symbol: its radius, and how far it
  /// is to the left of and above the middle.
  static const ballGloss = 0.03;
  static const ballGlossX = 0.128, ballGlossY = 0.132;

  /// How high the oval of a ring is between the middles of its band.
  static const ringOval = 0.34;

  /// The pictures of a hoop: how thick its rim is and how high the whole oval,
  /// the size of its net, and the size of the base of the net and how far its
  /// middle is below the rim.
  static const rimThick = 0.12, rimHeight = 0.42;
  static const netWidth = 1.133, netHeight = 1.883;
  static const netBaseWidth = 0.8, netBaseHeight = 0.245, netBaseDrop = 1.72;

  /// The badge of a target for one colour, as large as a ball: how far its
  /// middle hangs below the foot of the peg or the bottom of the net, and the
  /// width of its white rim.
  static const badgeDrop = 0.38;
  static const badgeRim = 0.03;

  /// The shape of a decor on top of a peg and at both ends of a rim: half its
  /// size, and how far the one on a peg sits above its end.
  static const pegDecorTop = 0.17, pegDecorLift = 0.05;
  static const rimDecorTop = 0.12;

  /// The dark bands of a decor on a ring: half the angle of one between two
  /// symbols, and the share of the coloured band that one along an edge takes,
  /// and that each of two takes along both edges.
  static const ringDecorGap = 0.11, ringDecorEdge = 0.3, ringDecorRail = 0.16;

  /// Those on a ball: the share of the radius that a dark rim takes, and half
  /// the angle of a cap; half the height of a belt, and the height of the waves
  /// over the dark half, both as a share of the radius.
  static const ballDecorRim = 0.24, ballDecorCap = 0.93;
  static const ballDecorBelt = 0.34, ballDecorWave = 0.3;

  /// A fish, along it from its middle towards the mouth: where its body ends
  /// at the back, where its tail fin grows out of the body and where it ends,
  /// and half the width of that end.
  static const fishBodyBack = -0.24;
  static const fishFinRoot = -0.16, fishFinEnd = -0.42, fishFinHalf = 0.13;

  /// Half the size of its symbol and where that is along it, the radius of
  /// its eye and where that is, towards the mouth and off the middle.
  static const fishSymbol = 0.09, fishSymbolX = 0.08;
  static const fishEye = 0.025, fishEyeX = 0.36, fishEyeY = 0.05;

  /// The picture of a hook: its size, and where the middle of its bend is from
  /// its left and top. Its ring is [hookRingX] to the left of that middle and
  /// [hookRingY] above it.
  static const hookWidth = 0.403, hookHeight = 0.638;
  static const hookBendX = 0.213, hookBendY = 0.451;
  static const hookRingX = 0.126, hookRingY = 0.374;

  /// How far below the middle of the bend of a hook its badge hangs as if from
  /// the foot of a peg: just clear of the hook.
  static const hookBadgeDrop = 0.1;

  /// The dark parts of a decor on a fish: where they are along it, behind and
  /// before the symbol, and half their size.
  static const fishDecorBehind = -0.13, fishDecorBefore = 0.27;
  static const fishDecorHalf = 0.055;

  /// How far off its middle line its dark back and its dark belly start.
  static const fishDecorSide = 0.05;

  /// The radius of the bend of a hook, how far above it the shape of a decor
  /// floats on the line, and half the size of that shape.
  static const hookBend = 0.09, floatLift = 0.55, floatDecorTop = 0.12;

  /// A coin is drawn turned towards the viewer: half the height of that oval,
  /// how much of it is the edge below the face, and half the size of its
  /// symbol.
  static const coinFace = 0.2, coinEdge = 0.04, coinSymbol = 0.09;

  /// The dark parts of a decor on a coin: how far from its middle they are,
  /// to each side of the symbol, half their size, and the width of a dark rim.
  static const coinDecorX = 0.24, coinDecorHalf = 0.05, coinDecorRim = 0.035;

  /// How far inside the edge of its face a dark ring is.
  static const coinDecorInset = 0.055;

  /// A bank: the width of its walls, half the width and the depth of the
  /// mark of its slot, and the shape of a decor on its roof, half its size
  /// and how far below the ridge.
  static const bankWall = 0.12, slotHalf = 0.035, slotDepth = 0.14;
  static const roofDecorTop = 0.09, roofDecorDrop = 0.26;

  /// The same for the picture of a bank, where the shape is below the window.
  static const bankDecorTop = 0.07, bankDecorDrop = 1.6;

  /// The light behind a target in which a piece is in place: how far it reaches
  /// past the target when the piece is about to score. Around a hook it starts
  /// at the middle of the bend.
  static const lightReach = 0.14, hookLightReach = 0.28;

  /// How far a target shakes to each side after a near miss, and how often.
  static const shakeReach = 0.07, shakes = 3;

  /// The size that a piece springs back from when it lands, as a share of its
  /// own.
  static const popFrom = 0.6;

  static const bubbleMin = 0.04;
  static const bubbleMax = 0.13;

  /// The most bubbles there are at once.
  static const mostBubbles = 160;

  /// The bubbles that burst out where a piece lands: how many, how far from its
  /// middle they start, or the first frame would show them all as one white
  /// spot, and how fast they are in m/s. Every [bubbleCalm] seconds they lose
  /// about two thirds of that speed.
  static const burstBubbles = 14, burstFrom = 0.35;
  static const burstSlow = 0.8, burstFast = 3.5;
  static const bubbleCalm = 0.5;

  /// Those that shoot up from the floor after the last piece, and the speed of
  /// the fastest one, which takes it to the lid while the result card waits.
  static const finaleBubbles = 120, finaleFast = 16.0;
  static const frameDp = 5.0;
  static const strandDp = 1.6;
  static const bubbleRimDp = 1.2;
}

/// Drawn over the tank and the pumps while the tutorial runs. Metres of the
/// physics world, except the names ending in Dp and those said otherwise.
abstract final class TutorialTokens {
  /// How long a word of praise stays.
  static const praiseSeconds = 1.0;

  static const dot = 10.0, dotNow = 14.0; // dp

  /// The ring that shows the air of a pump: its radius, as a multiple of the
  /// button's, and its width.
  static const airRadius = 1.2;
  static const airWidthDp = 7.0;

  /// Below this share of a full pump the ring turns red.
  static const airLow = 0.25;

  static const arrowSize = 0.24;
  static const arrowWidth = 0.14;
  static const pathDot = 0.06;
  static const pegGlow = 0.26;
  static const pegGlowWidth = 0.1;

  /// Seconds the hand takes to show a press or a release once.
  static const handSeconds = 2.2;
}
