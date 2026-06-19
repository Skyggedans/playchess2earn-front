/// Viewport width breakpoints for responsive layouts, aligned with the design
/// mockups.
///
/// At or below [tablet] the navigation collapses into a drawer and the game page
/// leaves its three-column desktop layout; at or below [mobile] it becomes a
/// single column with a bottom tab bar.
abstract final class AppBreakpoints {
  static const double tablet = 1024;
  static const double mobile = 700;
}
