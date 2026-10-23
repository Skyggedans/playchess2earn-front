import 'package:flutter/widgets.dart';

/// Picks between two layouts by the width of the area the widget occupies.
///
/// This is the default tool for structural layout decisions: it measures its
/// own constraints, so a block nested in a narrow pane stacks even on a wide
/// window. Reach for `context.windowSize` instead only when the decision is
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

/// Picks between two layouts by the width of the *window*.
///
/// The sibling of [AdaptiveArea], for the decisions that are genuinely about
/// the device rather than the room at hand: a CSS `@media` query is a viewport
/// query, so a rule ported straight out of a stylesheet belongs here. Measuring
/// the area instead shifts every such rule by the page gutter, which is how a
/// tablet ended up drawing one column where the mockup drew two.
///
/// [at] follows the same CSS `max-width` convention — a window exactly [at]
/// wide still gets [narrow].
class AdaptiveWindow extends StatelessWidget {
  const AdaptiveWindow({
    super.key,
    required this.at,
    required this.narrow,
    required this.wide,
  });

  /// Widest window that still gets [narrow].
  final double at;

  final WidgetBuilder narrow;
  final WidgetBuilder wide;

  @override
  Widget build(BuildContext context) {
    final builder = MediaQuery.sizeOf(context).width <= at ? narrow : wide;

    return builder(context);
  }
}

/// Which width a rung is compared against. See [AdaptiveArea] for the area's
/// case and [AdaptiveWindow] for the window's.
enum ResponsiveMeasure { area, window }

extension AdaptiveConstraints on BoxConstraints {
  /// Whether this area is at or below [breakpoint], i.e. gets the narrower
  /// treatment. Mirrors CSS `@media (max-width: breakpoint)`.
  bool isNarrowerThan(double breakpoint) => maxWidth <= breakpoint;
}

/// Lays children out in as many columns as the *available width* allows,
/// falling back to a single column when there is only room for one item.
///
/// This is the "grid if it fits, otherwise a column" heuristic: it measures the
/// region's own constraints via [LayoutBuilder], so it behaves correctly
/// regardless of device class — a tablet in portrait and a narrow desktop pane
/// both collapse to fewer columns automatically.
///
/// Tracks it cannot fill collapse, as `repeat(auto-fit, minmax(…, 1fr))` does:
/// a single child takes the whole row. A grid whose count comes from the design
/// rather than from the room keeps them — see [SteppedColumns].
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
    this.isStretched = false,
  });

  /// The narrowest an item may be before a column is dropped.
  final double minItemWidth;

  /// Horizontal gap between columns.
  final double spacing;

  /// Vertical gap between rows.
  final double runSpacing;

  /// Optional hard cap on the number of columns.
  final int? maxColumns;

  /// Whether items in a row share the height of the tallest, the way a CSS
  /// grid's `1fr` tracks do. See [SteppedColumns.isStretched].
  final bool isStretched;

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
          isStretched: isStretched,
          children: children,
        );
      },
    );
  }
}

/// Lays children out in a column count pinned to the design's width ladder.
///
/// [narrower] reads as CSS media queries do — `max width → columns` — and the
/// narrowest matching rung wins; wider than every rung, [columns] applies.
///
/// The count is the design's, not the children's: a ladder asking for three
/// keeps three tracks when a filter leaves one child, and that child stays one
/// track wide. This is what `repeat(3, 1fr)` does, and it is why a lone live
/// game sits where its card sat rather than stretching across the feed — it
/// also means the card no longer centres, which the mockup's grid does not do
/// either. [AdaptiveColumns] follows the other rule, `auto-fit`.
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
    this.isStretched = false,
    this.measure = .area,
  });

  /// Column count once the measured width is wider than every rung in
  /// [narrower].
  final int columns;

  /// `max width → column count`, narrowest match wins.
  final Map<double, int> narrower;

  /// Which width [narrower] is read against.
  ///
  /// The area by default. Pass [ResponsiveMeasure.window] when the ladder is a
  /// stylesheet's `@media` query — those are viewport queries, and comparing
  /// one against a content area shifts every rung by the page gutter.
  ///
  /// Only the *rung* follows this; item widths always come from the area,
  /// because that is the room there actually is to divide.
  final ResponsiveMeasure measure;

  /// Horizontal gap between columns.
  final double spacing;

  /// Vertical gap between rows.
  final double runSpacing;

  /// Whether items in a row share the height of the tallest.
  ///
  /// Off, items keep their own height and a row of cards comes out ragged at
  /// the bottom. On, the row is measured once and every item is given that
  /// height — what a CSS grid does for free, and what a design means when it
  /// draws a row of equal cards. Costs an extra intrinsic-height pass, so it is
  /// opt-in rather than the default.
  final bool isStretched;

  final List<Widget> children;

  int _columnsFor(double width) {
    final rungs = narrower.keys.toList()..sort();
    final matched = rungs.where((rung) => width <= rung);
    final count = matched.isEmpty ? columns : narrower[matched.first]!;

    // The count divides the row, so zero is not an option even from a ladder
    // that asks for it.
    return count < 1 ? 1 : count;
  }

  @override
  Widget build(BuildContext context) {
    // Read only when it is asked for, so a grid that measures its own area
    // does not take a dependency on the window it never consults.
    final window = measure == .window ? MediaQuery.sizeOf(context).width : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;

        return _ColumnsWrap(
          columns: _columnsFor(window ?? available),
          available: available,
          spacing: spacing,
          runSpacing: runSpacing,
          isStretched: isStretched,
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
    required this.isStretched,
    required this.children,
  });

  final int columns;
  final double available;
  final double spacing;
  final double runSpacing;
  final bool isStretched;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Clamped because a window-measured rung can ask for more columns than the
    // area has room for: with the area measuring its own rung the two could
    // never disagree, and a negative `SizedBox.width` asserts.
    final itemWidth = ((available - spacing * (columns - 1)) / columns).clamp(
      0.0,
      double.infinity,
    );

    if (!isStretched) {
      return Wrap(
        spacing: spacing,
        runSpacing: runSpacing,
        children: [
          for (final child in children)
            SizedBox(width: itemWidth, child: child),
        ],
      );
    }

    final runs = Iterable<int>.generate(
      (children.length / columns).ceil(),
    ).map((run) => children.skip(run * columns).take(columns));

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        for (final (index, run) in runs.indexed) ...[
          if (index > 0) SizedBox(height: runSpacing),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              children: [
                for (final (position, child) in run.indexed) ...[
                  if (position > 0) SizedBox(width: spacing),
                  SizedBox(width: itemWidth, child: child),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
