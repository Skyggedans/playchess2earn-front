import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/boost_quote.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';

import '../../support/pump_at.dart';

BoostQuote _quote(BoostTier tier, {required double cost}) => (
  tier: tier,
  targetPosition: tier == .surface ? 3 : 1,
  cost: cost,
  headroom: 0,
  unavailable: null,
);

/// The window, not an injected area: `.boost-foot` is a `@media` rule, so the
/// panel asks the viewport — which the app scales by `GlobalUiScale.factor`
/// before the layout sees it, so a 420 phone reaches the panel as 350.
Future<void> _pumpAtWidth(WidgetTester tester, double width) => pumpAtWidth(
  tester,
  width,
  // Scrolled, as it is in the lobby: the panel is taller than a phone.
  const SingleChildScrollView(child: _Panel()),
);

class _Panel extends StatelessWidget {
  const _Panel();

  @override
  Widget build(BuildContext context) {
    return BoostPanel(
      quotes: [_quote(.surface, cost: 11), _quote(.front, cost: 29)],
      position: 9,
      total: 45,
      sortLabel: 'Last update',
      balance: 100,
      onClose: () {},
      onConfirm: (_) {},
      onAddFunds: (_) {},
    );
  }
}

void main() {
  testWidgets('on a phone the footer buttons take the whole width', (
    tester,
  ) async {
    // `.boost-foot .btn { flex: 1 1 100% }` at ≤460 — side by side on a small
    // phone leaves neither of them a real tap target.
    await _pumpAtWidth(tester, 420);

    final confirm = tester.getSize(find.byType(GoldButton)).width;
    final cancel = tester.getSize(find.byType(GhostButton)).width;

    // Both the panel's full inner width. 420 reaches the layout as 350 through
    // the app's global scale, less its 18px padding a side.
    expect(confirm, cancel);
    expect(confirm, closeTo(350 - 2 * 18, 4));
  });

  testWidgets(
    'on a small phone the benefit runs under the price, not beside it',
    (tester) async {
      // `.boost-opt` regrids at ≤460 (`design/homepage.css:739`) into
      // 'pos name price' / 'pos benefit benefit': the rank keeps its column and
      // everything right of it stacks, so the sentence explaining what the tier
      // buys gets the whole width instead of a third of it.
      await _pumpAtWidth(tester, 420);

      final benefit = tester.getRect(
        find.text(t.lobby.boost.tierSurfaceBenefit),
      );
      final price = tester.getRect(find.byType(CoinAmount).first);

      expect(benefit.right, greaterThan(price.left));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('above it the price keeps its own column beside the benefit', (
    tester,
  ) async {
    await _pumpAtWidth(tester, 620);

    final benefit = tester.getRect(find.text(t.lobby.boost.tierSurfaceBenefit));
    final price = tester.getRect(find.byType(CoinAmount).first);

    expect(benefit.right, lessThanOrEqualTo(price.left));
  });

  testWidgets('above it they sit together at the end of the row', (
    tester,
  ) async {
    await _pumpAtWidth(tester, 620);

    final confirm = tester.getSize(find.byType(GoldButton)).width;
    final cancel = tester.getSize(find.byType(GhostButton)).width;

    // Each takes only the room its own label needs.
    expect(confirm, isNot(cancel));
    expect(confirm + cancel, lessThan(620 / 1.2 - 2 * 18));
    expect(tester.takeException(), isNull);
  });
}
