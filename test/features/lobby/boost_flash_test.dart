import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_flash.dart';

import '../../support/pump_at.dart';

/// Before this, a boost that worked left a toast and a silently reordered list —
/// which on sixteen near-identical rows is no confirmation at all.
///
/// Explicit pump durations only: the wash is an animation and never settles
/// inside `pumpAndSettle`'s patience for free.
void main() {
  testWidgets('a row that has not moved is left exactly as it was', (
    tester,
  ) async {
    await pumpAtWidth(
      tester,
      400,
      const BoostFlash(isActive: false, child: Text('row')),
    );

    expect(find.byType(DecoratedBox), findsNothing);
    expect(find.text('row'), findsOneWidget);
  });

  testWidgets('a row that has just risen is washed, then is not', (
    tester,
  ) async {
    await pumpAtWidth(
      tester,
      400,
      const BoostFlash(isActive: true, child: Text('row')),
    );

    final start = _wash(tester);

    expect(start, isNotNull);
    expect(start!.alpha, greaterThan(0));

    await tester.pump(const Duration(milliseconds: 1200));

    // Faded out on its own, without anything asking it to.
    expect(_wash(tester)?.alpha ?? 0, 0);
  });

  testWidgets('the rank carries the mark the mockup puts beside it', (
    tester,
  ) async {
    await pumpAtWidth(tester, 400, const BoostRiseMark());

    expect(find.text('▲'), findsOneWidget);
  });
}

Color? _wash(WidgetTester tester) {
  final boxes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));

  if (boxes.isEmpty) return null;

  return (boxes.first.decoration as BoxDecoration).color;
}
