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

    testWidgets('one item takes the row, the way auto-fit drops tracks', (
      tester,
    ) async {
      // The deliberate difference from [SteppedColumns]: this grid is
      // `repeat(auto-fit, minmax(minItemWidth, 1fr))`, and auto-fit collapses
      // the tracks it has nothing to put in. A pinned ladder keeps them.
      final grid = AdaptiveColumns(
        minItemWidth: 300,
        maxColumns: 3,
        children: _items(1),
      );

      expect(await pumpAndMeasure(tester, 1400, grid), 1400);
    });
  });

  group('SteppedColumns', () {
    Widget grid(int count) => SteppedColumns(
      columns: 3,
      narrower: {Breakpoints.tablet: 1, Breakpoints.wide: 2},
      children: _items(count),
    );

    testWidgets('the narrowest matching rung wins', (tester) async {
      expect(
        await pumpAndMeasure(tester, Breakpoints.tablet, grid(3)),
        Breakpoints.tablet,
      );
    });

    testWidgets('a wider area falls through to the next rung', (tester) async {
      expect(
        await pumpAndMeasure(tester, Breakpoints.tablet + 1, grid(3)),
        (Breakpoints.tablet + 1 - 16) / 2,
      );
    });

    testWidgets('wider than every rung uses the base count', (tester) async {
      expect(
        await pumpAndMeasure(tester, Breakpoints.wide + 1, grid(3)),
        (1181 - 32) / 3,
      );
    });

    testWidgets('fewer children than columns leaves the tracks standing', (
      tester,
    ) async {
      // `repeat(3, 1fr)` given one item keeps its three tracks and fills the
      // first; the item does not grow into the two it leaves empty. This is the
      // filtered "Live now" feed, where the one remaining card took the row.
      expect(await pumpAndMeasure(tester, 1400, grid(1)), (1400 - 32) / 3);
    });

    testWidgets('and the lone item stays in the first track', (tester) async {
      await pumpAndMeasure(tester, 1400, grid(1));

      expect(tester.getTopLeft(find.byKey(const ValueKey(0))).dx, 0);
    });

    testWidgets('a stretched grid keeps its empty tracks as well', (
      tester,
    ) async {
      final stretched = SteppedColumns(
        columns: 3,
        narrower: const {},
        isStretched: true,
        children: _items(1),
      );

      expect(await pumpAndMeasure(tester, 1400, stretched), (1400 - 32) / 3);
    });

    testWidgets('no children draws an empty grid rather than asserting', (
      tester,
    ) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: .ltr,
          child: SteppedColumns(columns: 3, narrower: {}, children: []),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('SteppedColumns measuring the window', () {
    Future<double> pumpInColumn(
      WidgetTester tester, {
      required double window,
      required double area,
      required ResponsiveMeasure measure,
    }) async {
      tester.view.physicalSize = Size(window, 2000);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery.fromView(
          view: tester.view,
          child: Directionality(
            textDirection: .ltr,
            child: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: area,
                child: SteppedColumns(
                  columns: 4,
                  narrower: {Breakpoints.phone: 1, Breakpoints.laptop: 2},
                  measure: measure,
                  children: _items(4),
                ),
              ),
            ),
          ),
        ),
      );

      return tester.getSize(find.byKey(const ValueKey(0))).width;
    }

    // The bench, stated against the ladder rather than in numbers that have to
    // be re-derived every time it moves (EG-632): a page one pixel into the
    // two-column band, whose own column is still inside the one-column rung.
    // Measuring the column draws one card where the page deserves two.
    const pageWindow = Breakpoints.phone + 1;
    const ownColumn = Breakpoints.phone;

    testWidgets('the area reads the column and gets the rung wrong', (
      tester,
    ) async {
      expect(
        await pumpInColumn(
          tester,
          window: pageWindow,
          area: ownColumn,
          measure: .area,
        ),
        ownColumn,
      );
    });

    testWidgets('the window reads the viewport and gets it right', (
      tester,
    ) async {
      expect(
        await pumpInColumn(
          tester,
          window: pageWindow,
          area: ownColumn,
          measure: .window,
        ),
        (ownColumn - 16) / 2,
      );
    });

    testWidgets('item widths still come from the area, never the window', (
      tester,
    ) async {
      // Window 1440 clears every rung, so four columns — but they are divided
      // out of the 600px the widget actually has.
      expect(
        await pumpInColumn(tester, window: 1440, area: 600, measure: .window),
        (600 - 48) / 4,
      );
    });

    testWidgets('a window-picked column count cannot go negative', (
      tester,
    ) async {
      // Four columns and three 16px gaps do not fit in 40px. The area has the
      // final say on size, so the item collapses to zero rather than asserting.
      expect(
        await pumpInColumn(tester, window: 1440, area: 40, measure: .window),
        0,
      );
    });
  });

  group('stretching a row', () {
    Future<void> pumpRagged(WidgetTester tester, {required bool isStretched}) {
      tester.view.physicalSize = const Size(600, 2000);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.reset);

      return tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Align(
            alignment: .topLeft,
            child: SizedBox(
              width: 600,
              child: SteppedColumns(
                columns: 2,
                narrower: const {},
                isStretched: isStretched,
                children: const [
                  SizedBox(key: ValueKey(0), height: 20),
                  SizedBox(key: ValueKey(1), height: 80),
                ],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('off, every item keeps its own height', (tester) async {
      await pumpRagged(tester, isStretched: false);

      expect(tester.getSize(find.byKey(const ValueKey(0))).height, 20);
    });

    testWidgets('on, the short item takes the tall one\'s height', (
      tester,
    ) async {
      await pumpRagged(tester, isStretched: true);

      expect(tester.getSize(find.byKey(const ValueKey(0))).height, 80);
      expect(tester.getSize(find.byKey(const ValueKey(1))).height, 80);
    });

    testWidgets('and the columns are still the width they were', (
      tester,
    ) async {
      await pumpRagged(tester, isStretched: true);

      expect(tester.getSize(find.byKey(const ValueKey(0))).width, 292);
      expect(tester.getTopLeft(find.byKey(const ValueKey(1))).dx, 308);
    });

    testWidgets('a second row sits a runSpacing below the first', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 2000);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        Directionality(
          textDirection: .ltr,
          child: Align(
            alignment: .topLeft,
            child: SizedBox(
              width: 600,
              child: SteppedColumns(
                columns: 2,
                narrower: const {},
                runSpacing: 10,
                isStretched: true,
                children: _items(3),
              ),
            ),
          ),
        ),
      );

      expect(tester.getTopLeft(find.byKey(const ValueKey(2))).dy, 20);
    });
  });
}
