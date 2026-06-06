import 'package:flutter/widgets.dart';

/// Semantic width buckets, aligned with the Material 3 window size classes.
///
/// Use these for *coarse* layout decisions (single column vs multi-column,
/// navigation style, content density). For the actual "how many blocks fit"
/// heuristic inside a region, prefer [LayoutBuilder] on the region's own
/// constraints — see `AdaptiveColumns` in `adaptive.dart`.
enum WindowSizeClass {
  /// Phones in portrait, very small windows. `< 600dp`.
  compact,

  /// Phones in landscape, tablets in portrait. `600dp – 840dp`.
  medium,

  /// Tablets in landscape, small desktop windows. `840dp – 1200dp`.
  expanded,

  /// Large desktop / browser windows. `>= 1200dp`.
  large;

  static const double mediumBreakpoint = 600;
  static const double expandedBreakpoint = 840;
  static const double largeBreakpoint = 1200;

  static WindowSizeClass fromWidth(double width) {
    if (width >= largeBreakpoint) {
      return WindowSizeClass.large;
    }

    if (width >= expandedBreakpoint) {
      return WindowSizeClass.expanded;
    }

    if (width >= mediumBreakpoint) {
      return WindowSizeClass.medium;
    }

    return WindowSizeClass.compact;
  }

  /// True for phones in portrait — the single-column, mobile-first case.
  bool get isCompact => this == WindowSizeClass.compact;

  /// True once we have room for side-by-side content.
  bool get isWide =>
      this == WindowSizeClass.expanded || this == WindowSizeClass.large;
}

extension WindowSizeContext on BuildContext {
  /// The current window size class, derived from the window width.
  ///
  /// Uses [MediaQuery.sizeOf] so widgets only rebuild when the size actually
  /// changes (not on every unrelated MediaQuery change).
  WindowSizeClass get windowSize =>
      WindowSizeClass.fromWidth(MediaQuery.sizeOf(this).width);

  bool get isCompact => windowSize.isCompact;

  bool get isWideWindow => windowSize.isWide;

  Orientation get orientation => MediaQuery.orientationOf(this);
}
