import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

/// Where each cell of the first [SteppedColumns] inside [block] was drawn, in
/// child order.
///
/// Read off the grid's own `children` rather than off the `Wrap` it builds when
/// its rows are ragged: a stretched grid lays each run out as a `Row` and has
/// no `Wrap` at all, so a helper that goes looking for one stops counting the
/// moment a caller asks for `isStretched`. The children are the cells either
/// way, and both the column count and the row height read off them.
List<Rect> gridCells(WidgetTester tester, Type block) {
  final grid = find
      .descendant(of: find.byType(block), matching: find.byType(SteppedColumns))
      .first;

  return tester
      .widget<SteppedColumns>(grid)
      .children
      .map((cell) => tester.getRect(find.byWidget(cell)))
      .toList();
}

/// How many of those cells share the top row.
///
/// Column counts were the one thing about the home blocks nothing asserted, and
/// that is exactly where the ladder went wrong: `.why-grid` drew a single
/// column across the whole 681–860 band because its rung was read against the
/// content column rather than the viewport. Counting the cells that share a
/// `top` states the rule the CSS states.
int topRowCount(WidgetTester tester, Type block) {
  final cells = gridCells(tester, block);
  final first = cells.first.top;

  return cells.where((cell) => (cell.top - first).abs() < 0.5).length;
}
