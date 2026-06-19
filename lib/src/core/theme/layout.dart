/// Structural layout tokens for the centered page content column shared by the
/// top-level screens (home, game, footer), so a maximised window caps the
/// content at one consistent width and inset rather than stretching edge to edge.
abstract final class AppLayout {
  /// Max width of the centered content column.
  static const double contentMaxWidth = 1320;

  /// Horizontal inset of the content column.
  static const double contentSidePadding = 22;

  /// Bottom breathing room below the scrolled content.
  static const double contentBottomPadding = 40;
}
