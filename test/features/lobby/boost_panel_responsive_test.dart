import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';

import '../../support/pump_at.dart';

BoostQuote _quote(BoostTier tier, {required double cost}) => (
  tier: tier,
  targetPosition: tier == .surface ? 3 : 1,
  cost: cost,
  headroom: 0,
  isAvailable: true,
);

/// The window, not an injected area: `.boost-foot` is a `@media` rule, so the
/// panel asks the viewport. `pumpAtWidth` puts the child straight into the
/// scaffold body, which makes the two the same number here.
Future<void> _pumpAtWidth(WidgetTester tester, double width) => pumpAtWidth(
  tester,
  width,
  BoostPanel(
    quotes: [_quote(.surface, cost: 11), _quote(.front, cost: 29)],
    position: 9,
    total: 45,
    sortLabel: 'Last update',
    balance: 100,
    onClose: () {},
    onConfirm: (_) {},
    onAddFunds: (_) {},
  ),
);

void main() {
  testWidgets('on a phone the footer buttons take the whole width', (
    tester,
  ) async {
    // `.boost-foot .btn { flex: 1 1 100% }` at ≤460 — side by side on a small
    // phone leaves neither of them a real tap target.
    await _pumpAtWidth(tester, 420);

    final confirm = tester.getSize(find.byType(GoldButton)).width;
    final cancel = tester.getSize(find.byType(GhostButton)).width;

    // Both the panel's full inner width — 420 less its padding and border.
    expect(confirm, cancel);
    expect(confirm, closeTo(420 - 2 * 18, 4));
  });

  testWidgets('above it they sit together at the end of the row', (
    tester,
  ) async {
    await _pumpAtWidth(tester, 620);

    final confirm = tester.getSize(find.byType(GoldButton)).width;
    final cancel = tester.getSize(find.byType(GhostButton)).width;

    // Each takes only the room its own label needs.
    expect(confirm, isNot(cancel));
    expect(confirm + cancel, lessThan(620 - 2 * 18));
    expect(tester.takeException(), isNull);
  });
}
