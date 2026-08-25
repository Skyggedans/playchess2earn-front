import 'package:flutter/widgets.dart';
import 'package:pc2e_responsive/window_size_class.dart';

/// Picks between two layouts by the width of the area the widget occupies.
///
/// This is the default tool for structural layout decisions: it measures its
/// own constraints, so a block nested in a narrow pane stacks even on a wide
/// window. Reach for [WindowSizeContext] instead only when the decision is
/// genuinely about the device (shell navigation, page tiers).
///
/// [at] follows the CSS `max-width` convention — an area exactly [at] wide
/// still gets [narrow].
///
/// ```dart
/// AdaptiveArea(
///   at: Breakpoints.laptop,
///   narrow: (context) => const _Stacked(),
///   wide: (context) => const _SideBySide(),
/// );
/// ```
class AdaptiveArea extends StatelessWidget {
  const AdaptiveArea({
    super.key,
    required this.at,
    required this.narrow,
    required this.wide,
  });

  /// Widest area that still gets [narrow].
  final double at;

  final WidgetBuilder narrow;
  final WidgetBuilder wide;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final builder = constraints.isNarrowerThan(at) ? narrow : wide;

        return builder(context);
      },
    );
  }
}

extension AdaptiveConstraints on BoxConstraints {
  /// Whether this area is at or below [breakpoint], i.e. gets the narrower
  /// treatment. Mirrors CSS `@media (max-width: breakpoint)`.
  bool isNarrowerThan(double breakpoint) => maxWidth <= breakpoint;
}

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
///
/// When the design pins specific column counts to specific widths, the
/// heuristic cannot always reproduce them (one [minItemWidth] has to satisfy
/// every rung at once). Use [SteppedColumns] there.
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

        return _ColumnsWrap(
          columns: columns,
          available: available,
          spacing: spacing,
          runSpacing: runSpacing,
          children: children,
        );
      },
    );
  }
}

/// Lays children out in a column count pinned to the design's width ladder.
///
/// [narrower] reads as CSS media queries do — `max area width → columns` — and
/// the narrowest matching rung wins; wider than every rung, [columns] applies.
///
/// ```dart
/// // 3-up by default, 2-up at or below 1180, single column at or below 860.
/// SteppedColumns(
///   columns: 3,
///   narrower: {Breakpoints.tablet: 1, Breakpoints.wide: 2},
///   children: cards,
/// );
/// ```
class SteppedColumns extends StatelessWidget {
  const SteppedColumns({
    super.key,
    required this.columns,
    required this.narrower,
    required this.children,
    this.spacing = 16,
    this.runSpacing = 16,
  });

  /// Column count once the area is wider than every rung in [narrower].
  final int columns;

  /// `max area width → column count`, narrowest match wins.
  final Map<double, int> narrower;

  /// Horizontal gap between columns.
  final double spacing;

  /// Vertical gap between rows.
  final double runSpacing;

  final List<Widget> children;

  int _columnsFor(double width) {
    final rungs = narrower.keys.toList()..sort();
    final matched = rungs.where((rung) => width <= rung);

    return matched.isEmpty ? columns : narrower[matched.first]!;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;

        return _ColumnsWrap(
          columns: _columnsFor(available).clamp(1, children.length),
          available: available,
          spacing: spacing,
          runSpacing: runSpacing,
          children: children,
        );
      },
    );
  }
}

class _ColumnsWrap extends StatelessWidget {
  const _ColumnsWrap({
    required this.columns,
    required this.available,
    required this.spacing,
    required this.runSpacing,
    required this.children,
  });

  final int columns;
  final double available;
  final double spacing;
  final double runSpacing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final itemWidth = (available - spacing * (columns - 1)) / columns;

    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      children: [
        for (final child in children) SizedBox(width: itemWidth, child: child),
      ],
    );
  }
}
