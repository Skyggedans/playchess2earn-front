import 'package:flutter/widgets.dart';

/// The single source of truth for the app's colours.
///
/// Reduced to two brand swatches — **yellow** (primary) and **blue**
/// (secondary) — over a **navy** neutral, plus the two semantic status colours
/// (green / red) that genuinely can't be expressed as yellow or blue. Both the
/// main [ThemeData] and the home screens build on these tokens, so there is no
/// separate palette to keep in sync.
///
/// The one admitted exception is the **join / bet** pair: a cool green and a
/// pink-to-violet that grade a stake's size on a live seat (design `hub.css`
/// `.lc-join.tier-*`, `tokens.css` `--bet-1/--bet-2`). They are not status
/// colours — nothing is right or wrong about a bigger stake — and the brand
/// gold is already the middle rung of that ladder, so the two ends need hues of
/// their own.
abstract final class Palette {
  // ---- yellow (primary) + shades ----
  static const yellow = Color(0xFFE3B172);
  static const yellowSoft = Color(0xFFEEC491);
  static const yellowBright = Color(0xFFDEA259);
  static const yellowDeep = Color(0xFFDC9947);

  // ---- blue (secondary) + shades ----
  static const blue = Color(0xFF5B6CF0);
  static const blueBright = Color(0xFF6D7BF5);
  static const blueDeep = Color(0xFF5B40D6);

  // ---- navy (neutral / surfaces), darkest → lightest ----
  static const navy0 = Color(0xFF080C22);
  static const navy1 = Color(0xFF0A0F29);
  static const navy2 = Color(0xFF121638);
  static const navy3 = Color(0xFF171F5B);
  static const navy4 = Color(0xFF1D2870);

  // ---- status (kept as the only non-brand hues) ----
  static const green = Color(0xFF38CC5D);
  static const red = Color(0xFFFD6746);
  static const redSoft = Color(0xFFFF8D77);

  /// Caution, between the brand gold and the danger red (design `#f0a13b`).
  ///
  /// A third band the responsible-play surfaces genuinely need: gold is the
  /// accent everything already uses, red means "this is refused", and a
  /// scheduled limit raise or a running timeout is neither. Gold would make
  /// them read as decoration; red, as a refusal.
  ///
  /// Named `caution` rather than `amber` so it is not mistaken for
  /// [amberDiagonalGradient], which is the gold panel gradient.
  static const caution = Color(0xFFF0A13B);

  /// "Here, but not doing anything" (design `players.css` `.pc-status.idle`).
  ///
  /// A fourth presence dot, and it has to be its own hue: green already means
  /// online, gold means in a game, and [inkFaint] means offline — so idle can
  /// only borrow one of those and say something untrue. A dimmed green reads as
  /// present-but-quiet, which is exactly what it is.
  static const idle = Color(0xFF8A8F6A);

  // ---- sponsor mission catalog groups (design `sponsors.css`) ----
  //
  // The first two groups reuse [green] and [yellow]; these are the other three.
  static const catalogSkill = Color(0xFF9DB5FF);
  static const catalogBrand = Color(0xFFDDE66A);
  static const catalogAdvocacy = Color(0xFFFF9B82);

  // ---- join / bet pair (the live-seat stake tiers) ----
  //
  // `joinGreen` is deliberately not [green]: the status green says "online" or
  // "won", and a low-stake Join is neither. [onJoinGreen] is the ink the design
  // sets on it (`#06250f`), dark enough to read on the light end of the run.
  static const joinGreen = Color(0xFF46D07A);
  static const joinGreenDeep = Color(0xFF2FA971);
  static const onJoinGreen = Color(0xFF06250F);
  static const bet1 = Color(0xFFF0407F);
  static const bet2 = Color(0xFF8B3BD6);

  /// The ink on the bet run (`.tier-high { color: #fff }`): plain white, named
  /// here so the ladder's third rung is a token like its other two.
  static const onBet = Color(0xFFFFFFFF);

  // ---- podium metals (1st / 2nd / 3rd) ----
  //
  // The only three hues in the app that are not brand or status: a podium reads
  // as gold-silver-bronze or it does not read as a podium. Taken from the
  // mockups' flat lobby medals (design/lobby.css `.medal`).
  static const medalGold = Color(0xFFF3C969);
  static const medalSilver = Color(0xFFCFD3DA);
  static const medalBronze = Color(0xFFD99A6C);

  // ---- text / on-colours ----
  static const ink = Color(0xFFF8EFE9);
  static const inkDim = Color(0xFFB6B1AC);
  static const inkFaint = Color(0xFF6E7494);
  static const onPrimary = Color(0xFF2A1D0C);

  // ---- hairlines ----
  static const line = Color(0x1AF8EFE9); // ink @ 10%
  static const lineStrong = Color(0x47E3B172); // yellow @ 28%

  // ---- translucent yellow fills (selection / hover tints) ----
  static const yellowGlow = Color(0x66E3B172); // yellow @ 40%, brand glow
  static const yellowFill08 = Color(0x14E3B172);
  static const yellowFill12 = Color(0x1FE3B172);
  static const yellowFill14 = Color(0x24E3B172);
  static const yellowFill16 = Color(0x29E3B172);
  static const yellowFill20 = Color(0x33E3B172);

  /// The strip of the player to move (EG-809): a gold read across a room,
  /// under which ink and the gold label still pass AA on the navy surfaces.
  static const yellowFill25 = Color(0x40E3B172);

  static const greenFill08 = Color(0x1438CC5D);
  static const greenFill16 = Color(0x2938CC5D);
  static const greenFill20 = Color(0x3338CC5D);
  static const greenBorder = Color(0x4038CC5D); // green @ 25%
  static const greenBorderStrong = Color(0x6638CC5D); // green @ 40%
  static const redFill12 = Color(0x1FFD6746);
  static const redFill16 = Color(0x29FD6746);
  static const blueFill16 = Color(0x295B6CF0);
  static const cautionFill12 = Color(0x1FF0A13B);
  static const cautionBorder = Color(0x59F0A13B); // caution @ 35%
  static const redBorder = Color(0x59FD6746); // red @ 35%

  // ---- follow-heart pink (the leaderboard follow toggle, design `.ac-icon`) ----
  static const heartPink = Color(0xFFFD6A8C);
  static const heartPinkBorder = Color(0x66FD6A8C); // pink @ 40%
  static const heartPinkFill = Color(0x1FFD6A8C); // pink @ 12%

  // ---- piece / side swatches ----
  static const pieceWhite = Color(0xFFF3ECDD); // warm cream, White pieces/side
  static const pieceBlack = Color(0xFF14183A); // deep navy, Black pieces/side

  // ---- the crowd's "who wins?" split (design tournament-v2.css `.t2vote-bar`;
  // its White share is [pieceWhite]) ----
  static const voteDraw = Color(0xFF5A608C); // slate between the two sides
  static const voteBlack = Color(0xFF2B3060); // Black's share, lifted off navy3

  // ---- game-screen panel shades ----
  static const navyPanel = Color(0xFF0E1540); // raised blue panel / icon tiles
  static const navyVideoTile = Color(0xFF0C1130); // video tile backdrop
  static const whiteSideOverlay = Color(0x0BF8EFE9); // ink @ 4.5%, White tiles
  static const blackSideOverlay = Color(0x80060A1C); // deep @ 50%, Black tiles
  static const overlayBadge = Color(0xB30A0F29); // navy1 @ 70%, chips on video
  static const overlayScrim = Color(0xD6080B1C); // scrim behind tile overlays
  static const rowStripe = Color(0x05FFFFFF); // ink @ 2%, zebra list rows
}

/// Amber → gold gradient for primary actions and the money panel.
const LinearGradient primaryGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Palette.yellowSoft, Palette.yellowBright],
);

/// The amber panel gradient, running corner to corner (the design's 135°) —
/// for surfaces rather than buttons, where the diagonal keeps a wide panel from
/// banding. [primaryGradient] stays vertical for controls.
const LinearGradient amberDiagonalGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Palette.yellowSoft, Palette.yellowBright],
);

/// The same amber ramp, left to right — the design's 90° (`profile.css:251`),
/// for a bar that fills sideways. [primaryGradient] stays vertical for
/// controls and [amberDiagonalGradient] diagonal for panels; a bar drawn with
/// either of those bands along the wrong axis.
const LinearGradient amberBarGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Palette.yellowSoft, Palette.yellowBright],
);

/// Blue gradient for the secondary ("place bet" / "add funds") action.
const LinearGradient secondaryGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Palette.blueBright, Palette.blueDeep],
);

/// The low-stake Join (design `.lc-join.tier-low`, 135°): a stake a newcomer
/// can afford reads as the calm end of the ladder.
const LinearGradient joinGreenGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Palette.joinGreen, Palette.joinGreenDeep],
);

/// The bet pill's pink-to-violet run (`--bet-1` → `--bet-2`, 135°): the high
/// end of the stake ladder, and the only place these two hues appear.
const LinearGradient betGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Palette.bet1, Palette.bet2],
);

const List<BoxShadow> surfaceShadow = [
  BoxShadow(
    color: Color(0xA6000000),
    blurRadius: 50,
    offset: Offset(0, 18),
    spreadRadius: -20,
  ),
];

const List<BoxShadow> primaryShadow = [
  BoxShadow(
    color: Color(0x59E3B172),
    blurRadius: 40,
    offset: Offset(0, 10),
    spreadRadius: -12,
  ),
];
