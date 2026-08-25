import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

List<Widget> _items(int count) => [
  for (final index in Iterable<int>.generate(count))
    SizedBox(key: ValueKey(index), height: 10),
];

void main() {
  Future<double> pumpAndMeasure(
    WidgetTester tester,
    double width,
    Widget grid,
  ) async {
    tester.view.physicalSize = Size(width, 2000);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Align(
          alignment: .topLeft,
          child: SizedBox(width: width, child: grid),
        ),
      ),
    );

    return tester.getSize(find.byKey(const ValueKey(0))).width;
  }

  group('AdaptiveColumns', () {
    testWidgets('drops a column when items no longer fit', (tester) async {
      final grid = AdaptiveColumns(minItemWidth: 300, children: _items(3));

      // (600 + 16) / 316 -> 1 column.
      expect(await pumpAndMeasure(tester, 600, grid), 600);
      // (632 + 16) / 316 -> 2 columns.
      expect(await pumpAndMeasure(tester, 632, grid), 308);
    });

    testWidgets('maxColumns caps the heuristic', (tester) async {
      final grid = AdaptiveColumns(
        minItemWidth: 300,
        maxColumns: 2,
        children: _items(4),
      );

      expect(await pumpAndMeasure(tester, 1400, grid), 692);
    });
  });

  group('SteppedColumns', () {
    Widget grid(int count) => SteppedColumns(
      columns: 3,
      narrower: {Breakpoints.tablet: 1, Breakpoints.wide: 2},
      children: _items(count),
    );

    testWidgets('the narrowest matching rung wins', (tester) async {
      expect(await pumpAndMeasure(tester, Breakpoints.tablet, grid(3)), 860);
    });

    testWidgets('a wider area falls through to the next rung', (tester) async {
      expect(
        await pumpAndMeasure(tester, Breakpoints.tablet + 1, grid(3)),
        (861 - 16) / 2,
      );
    });

    testWidgets('wider than every rung uses the base count', (tester) async {
      expect(
        await pumpAndMeasure(tester, Breakpoints.wide + 1, grid(3)),
        (1181 - 32) / 3,
      );
    });

    testWidgets('never asks for more columns than there are children', (
      tester,
    ) async {
      expect(await pumpAndMeasure(tester, 1400, grid(2)), 692);
    });
  });
}
