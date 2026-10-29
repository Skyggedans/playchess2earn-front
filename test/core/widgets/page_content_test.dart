import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';

import '../../support/pump_at.dart';

/// The content column, measured at the two frames the design hands over.
///
/// The gutter and the cap are two numbers that only make sense together: the
/// padding sits outside the cap, so a maximised window lands on the desktop
/// frame's 48px inset without anyone naming 48 anywhere.
Future<void> _pumpAt(WidgetTester tester, double width) => pumpAtWidth(
  tester,
  width,
  const PageContent(child: SizedBox.expand()),
  // This file asserts `PageContent`'s own arithmetic — its cap and its
  // gutter — not what a device of that width gets, so it measures the
  // logical space the widget is handed rather than a scaled window.
  isScaled: false,
);

void main() {
  testWidgets('the desktop frame gets a 1344 column inset 48 from each edge', (
    tester,
  ) async {
    await _pumpAt(tester, 1440);

    final column = find.byType(SizedBox);

    expect(tester.getSize(column).width, 1344);
    expect(tester.getTopLeft(column).dx, 48);
    expect(tester.getTopRight(column).dx, 1440 - 48);
  });

  testWidgets('the mobile frame gets the whole width bar its 16px gutter', (
    tester,
  ) async {
    await _pumpAt(tester, 390);

    final column = find.byType(SizedBox);

    expect(tester.getSize(column).width, 358);
    expect(tester.getTopLeft(column).dx, 16);
  });

  testWidgets('the phone rung is inclusive, the way the ladder reads', (
    tester,
  ) async {
    await _pumpAt(tester, Breakpoints.phone);

    expect(tester.getSize(find.byType(SizedBox)).width, Breakpoints.phone - 32);
  });

  testWidgets('a hair above the rung the gutter widens', (tester) async {
    await _pumpAt(tester, Breakpoints.phone + 1);

    expect(
      tester.getSize(find.byType(SizedBox)).width,
      Breakpoints.phone + 1 - 44,
    );
  });

  testWidgets('a page may name its own gutter when it runs a width ladder', (
    tester,
  ) async {
    await pumpAtWidth(
      tester,
      1440,
      isScaled: false,
      const PageContent(
        sidePadding: 34,
        maxWidth: 900,
        child: SizedBox.expand(),
      ),
    );

    // The cap still wins; the override only decides what happens below it.
    expect(tester.getSize(find.byType(SizedBox)).width, 900);
  });
}
