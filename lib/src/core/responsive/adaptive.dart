import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/core/responsive/window_size_class.dart';

/// Picks a builder based on the current [WindowSizeClass].
///
/// Only [compact] is required; coarser builders fall back to the nearest
/// smaller one that is provided. This keeps call sites terse — supply just the
/// breakpoints where the layout actually changes.
///
/// ```dart
/// Adaptive(
///   compact: (context) => const _MobileLayout(),
///   expanded: (context) => const _DesktopLayout(),
/// );
/// ```
class Adaptive extends StatelessWidget {
  const Adaptive({
    super.key,
    required this.compact,
    this.medium,
    this.expanded,
    this.large,
  });

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder? expanded;
  final WidgetBuilder? large;

  @override
  Widget build(BuildContext context) {
    final builder = switch (context.windowSize) {
      WindowSizeClass.large => large ?? expanded ?? medium ?? compact,
      WindowSizeClass.expanded => expanded ?? medium ?? compact,
      WindowSizeClass.medium => medium ?? compact,
      WindowSizeClass.compact => compact,
    };

    return builder(context);
  }
}

/// Lays children out in as many columns as the *available width* allows,
/// falling back to a single column when there is only room for one item.
///
/// This is the "grid if it fits, otherwise a column" heuristic: it measures the
/// region's own constraints via [LayoutBuilder], so it behaves correctly
/// regardless of device class — a tablet in portrait and a narrow desktop pane
/// both collapse to fewer columns automatically.
class AdaptiveColumns extends StatelessWidget {
  const AdaptiveColumns({
    super.key,
    required this.minItemWidth,
    required this.children,
    this.spacing = 16,
    this.runSpacing = 16,
    this.maxColumns,
  });

  /// The narrowest an item may be before a column is dropped.
  final double minItemWidth;

  /// Horizontal gap between columns.
  final double spacing;

  /// Vertical gap between rows.
  final double runSpacing;

  /// Optional hard cap on the number of columns.
  final int? maxColumns;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;

        var columns = ((available + spacing) / (minItemWidth + spacing))
            .floor()
            .clamp(1, children.length);

        if (maxColumns != null) {
          columns = columns.clamp(1, maxColumns!);
        }

        final itemWidth = (available - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}
