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
///
/// Widths here are **window** widths, the way a device reports them. The app
/// lays out inside `GlobalUiScale`, so the column is computed from
/// `width / 1.2` — which is why the numbers below are not the mockup's.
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
    testWidgets('is held by the gutter on the 834 bench', (tester) async {
      // 834 reaches the layout as 695, which is inside the phone rung — so the
      // 14px gutter binds before the 680 cap does, and the tablet bench gets a
      // narrower column than the mockup's 640 rather than a wider one.
      expect(await _columnWidthAt(tester, 834), 695 - 2 * 14);
    });

    testWidgets('is held by the shared cap on a desktop', (tester) async {
      // 1440 → 1200 logical, less the 26 gutter each side.
      expect(await _columnWidthAt(tester, 1440), 1148);
    });

    testWidgets('spends only the phone gutter on a phone', (tester) async {
      // 390 → 325 logical; 14 a side, not the shared ladder's 16.
      expect(await _columnWidthAt(tester, 390), 325 - 2 * 14);
    });

    testWidgets('reaches the tablet cap well before a tablet', (tester) async {
      // 900 → 750 logical, which is already inside the ≤860 rung: the cap binds
      // from a real window of about 816 upward, not from 860.
      expect(await _columnWidthAt(tester, 900), 680);
    });
  });

  group('the stacked create-game rail', () {
    testWidgets('is capped and centred between the two rungs', (tester) async {
      // The 861–980 band in logical pixels is a real window of 1034–1176.
      await _columnWidthAt(tester, 1100);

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
