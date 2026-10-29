import 'package:pc2e_responsive/pc2e_responsive.dart';

/// Structural layout tokens for the centered page content column shared by the
/// top-level screens (home, game, footer), so a maximised window caps the
/// content at one consistent width and inset rather than stretching edge to edge.
abstract final class AppLayout {
  /// Height of the top app bar. Shared by the shell's [AppBar] and the landing's
  /// public top bar so the two can't drift apart.
  static const double appBarHeight = 56;

  /// Max width of the content column itself — the text and cards, not the
  /// padded box around them.
  ///
  /// 1440 − 96, from the desktop handoff frame's 48px gutters
  /// (`design/frames.css:20`). Because the gutter sits *outside* this cap, a
  /// window wider than 1388 reaches exactly that: 22px of padding plus whatever
  /// [Center] adds to the sides, which at 1440 is 26 — 48 in total.
  ///
  /// **Deliberately wider than the mockup, by 108px.** `design/styles.css:6`
  /// sets `box-sizing: border-box`, so `.app-wrap`'s `max-width: 1280` with
  /// `padding: 0 22px` (`design/styles.css:76`) is 1236 of *content* — and
  /// `frames.css` turns out to be the Puzzles-hub artboard rather than what a
  /// page renders. Reading this token off the mockup would mean re-deciding
  /// every page's column at once (each names its own: `.pf` 1228, `.pl` 1328,
  /// `.wt` 1268), which is a project, not a fix. Kept as it stands, on purpose;
  /// see [homeMaxWidthFor] for the same call on the home column.
  static const double contentMaxWidth = 1344;

  /// Bottom breathing room below the scrolled content.
  static const double contentBottomPadding = 40;

  /// Horizontal inset of the content column on a window [width] wide.
  ///
  /// The mockup names two: `.app-wrap` carries 22, and the 390 frame pins 16.
  /// Everything above the phone tier is the cap's business, not the gutter's.
  ///
  /// Feed this the *window* ([MediaQuery.sizeOf]) — never a [LayoutBuilder]'s
  /// `maxWidth`. The gutter is a page-tier decision, and a page hosted inside a
  /// narrow pane would otherwise take the phone inset on a desktop.
  static double sidePaddingFor(double width) =>
      width <= Breakpoints.phone ? 16 : 22;

  /// Max width of the home column on a window [width] wide.
  ///
  /// `.hp` is 1320 like every other page — until `≤860`, where the mockup pins
  /// it to 680 (`design/homepage.css:661`). That cap is not cosmetic: it is what
  /// leaves the lobby room to reflow its row. Reading the mockup's table rule
  /// without this one gives a tablet a seven-column table in a 790px column.
  ///
  /// **Both numbers are border-box in the mockup and content-box here**, so the
  /// column runs 40px wide of `.hp` on a tablet (640 there, 680 here) and 76px
  /// wide on a desktop (1268 vs [contentMaxWidth]). Left as it stands on
  /// purpose — the tablet cap earns its keep by forcing the card layout, which
  /// it does at either number, and narrowing the desktop column here alone
  /// would put home out of step with every other page for no gain.
  ///
  /// **The 680 no longer binds, and is kept as a floor rather than deleted.**
  /// A cap is not a rung and was not divided by the zoom (EG-632), but the
  /// rung around it was: at or below a tablet the width is now at most 716.67
  /// logical, and [homeSidePaddingFor]'s 20px each side already leaves 676.67
  /// — three pixels under the cap, so the gutter always gets there first. The
  /// job the cap was written for is done by the rung itself now, and the
  /// column is 676.67 where it used to be 680. It stays because it is the
  /// documented reason the tablet column is narrow, and because a rung that
  /// moves back would need it again.
  static double homeMaxWidthFor(double width) =>
      width <= Breakpoints.tablet ? 680 : contentMaxWidth;

  /// Bottom breathing room under the home column: 100 / 84 / 72.
  ///
  /// Home only, and separate from [contentBottomPadding] because that one is
  /// shared with the tournament and sponsor pages. `.hp` steps its padding
  /// three times (`design/homepage.css:6,643,696`) and this is the half of it
  /// the flat 40 was flattening — the gap between the last card and the mission
  /// band.
  static double homeBottomPaddingFor(double width) => switch (width) {
    <= Breakpoints.phone => 72,
    <= Breakpoints.laptop => 84,
    _ => 100,
  };

  /// Horizontal inset of the home column: 26 / 20 / 14.
  ///
  /// Home only. The shared ladder has two steps because `.app-wrap` names two;
  /// `.hp` names three (`design/homepage.css:6,643,696`), and the third is what
  /// keeps a 390 phone from spending 40 of its 390 on gutters.
  static double homeSidePaddingFor(double width) => switch (width) {
    <= Breakpoints.phone => 14,
    <= Breakpoints.laptop => 20,
    _ => 26,
  };
}
