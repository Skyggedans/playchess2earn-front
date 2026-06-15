/// Shared spacing tokens used across screens.
///
/// Keeping these in one place ensures every screen uses the same outer content
/// padding and the same gap between sibling panels, rather than re-declaring
/// magic numbers locally.
abstract final class AppSpacing {
  /// Outer padding applied to top-level screen content. Identical on every
  /// screen so content aligns to the same edges throughout the app.
  static const double page = 16;

  /// Standard gap between sibling panels, cards or columns.
  static const double gap = 16;
}
