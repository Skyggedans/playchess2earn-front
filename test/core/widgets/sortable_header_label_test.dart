import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/sortable_header_label.dart';

import '../../support/pump_at.dart';

enum _Column { name, money }

/// The arrow is the whole widget.
///
/// It deliberately says more than the design's header does: the design shows a
/// caret that never changes and advertises sortability only on hover, which on
/// a touch screen means it advertises nothing.
void main() {
  Future<void> pumpLabel(
    WidgetTester tester, {
    required _Column field,
    required _Column active,
    required bool isAscending,
    ValueChanged<_Column>? onTap,
  }) => pumpAtWidth(
    tester,
    400,
    SortableHeaderLabel<_Column>(
      label: 'Total won',
      field: field,
      active: active,
      isAscending: isAscending,
      onTap: onTap ?? (_) {},
    ),
    isScaled: false,
  );

  Color colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color!;

  testWidgets('an inactive column offers both directions', (tester) async {
    await pumpLabel(tester, field: .money, active: .name, isAscending: false);

    expect(find.text('▲▼'), findsOneWidget);
    expect(colorOf(tester, 'TOTAL WON'), Palette.inkDim);
  });

  testWidgets('the active column shows the direction it is in', (tester) async {
    await pumpLabel(tester, field: .money, active: .money, isAscending: false);

    expect(find.text('▼'), findsOneWidget);
    expect(colorOf(tester, 'TOTAL WON'), Palette.yellow);

    await pumpLabel(tester, field: .money, active: .money, isAscending: true);

    expect(find.text('▲'), findsOneWidget);
  });

  testWidgets('tapping reports its own column', (tester) async {
    final tapped = <_Column>[];

    await pumpLabel(
      tester,
      field: .money,
      active: .name,
      isAscending: false,
      onTap: tapped.add,
    );

    await tester.tap(find.text('TOTAL WON'));

    expect(tapped, [_Column.money]);
  });
}
