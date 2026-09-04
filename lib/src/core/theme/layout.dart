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
  /// The desktop handoff frame is 1440 wide with 48px gutters, so the column it
  /// hands over is 1440 − 96. Because the gutter sits *outside* this cap, a
  /// window wider than 1388 reaches exactly that: 22px of padding plus whatever
  /// [Center] adds to the sides, which at 1440 is 26 — 48 in total.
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
  /// leaves the lobby ~636px of room, which is the width at which its row is
  /// meant to reflow. Reading the mockup's table rule without this one gives a
  /// tablet a seven-column table in a 790px column.
  static double homeMaxWidthFor(double width) =>
      width <= Breakpoints.tablet ? 680 : contentMaxWidth;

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
