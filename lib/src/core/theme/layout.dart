/// Structural layout tokens for the centered page content column shared by the
/// top-level screens (home, game, footer), so a maximised window caps the
/// content at one consistent width and inset rather than stretching edge to edge.
abstract final class AppLayout {
  /// Height of the top app bar. Shared by the shell's [AppBar] and the landing's
  /// public top bar so the two can't drift apart.
  static const double appBarHeight = 56;

  /// Max width of the centered content column.
  static const double contentMaxWidth = 1320;

  /// Horizontal inset of the content column.
  static const double contentSidePadding = 22;

  /// Bottom breathing room below the scrolled content.
  static const double contentBottomPadding = 40;
}
