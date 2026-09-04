import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/pump_at.dart';

/// The home content column is `.hp`: a cap and a gutter that both step, and
/// whose product is the room every block below them gets. The lobby's own
/// reflow hangs off this number, so it is worth asserting directly.
Future<double> _columnWidthAt(WidgetTester tester, double width) async {
  await pumpAtWidth(
    tester,
    width,
    const HomePage(),
    scope: (shell) => ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
      child: shell,
    ),
  );

  // The hero stretches across the column, so its box is the column's width.
  return tester.getSize(find.byType(HeroBlock)).width;
}

void main() {
  group('the home content column', () {
    testWidgets('takes the mockup cap of 680 on a tablet', (tester) async {
      // 834 − 2·20 would be 794; `.hp{max-width:680}` at ≤860 is what stops it,
      // and that 680 is what leaves the lobby the room it reflows at.
      expect(await _columnWidthAt(tester, 834), 680);
    });

    testWidgets('takes the shared cap on a desktop', (tester) async {
      expect(await _columnWidthAt(tester, 1440), 1344);
    });

    testWidgets('spends only the phone gutter on a phone', (tester) async {
      // 14 a side, not the shared ladder's 16 — `.hp` names a third step.
      expect(await _columnWidthAt(tester, 390), 390 - 2 * 14);
    });

    testWidgets('spends the middle gutter between the two', (tester) async {
      expect(await _columnWidthAt(tester, 900), 900 - 2 * 20);
    });
  });

  group('the stacked create-game rail', () {
    testWidgets('is capped and centred in the 861-980 band', (tester) async {
      await _columnWidthAt(tester, 900);

      final rail = tester.getSize(find.byType(CreateGameForm)).width;

      expect(rail, 620);
    });

    testWidgets('takes the whole column once the page is pinned', (
      tester,
    ) async {
      // At ≤860 the mockup releases the rail cap because `.hp` is already 680.
      final column = await _columnWidthAt(tester, 834);

      expect(tester.getSize(find.byType(CreateGameForm)).width, column);
    });
  });
}
