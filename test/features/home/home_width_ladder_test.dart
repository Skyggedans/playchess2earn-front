import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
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
      // 834 reaches the layout as 695. That is above the phone rung now, so
      // the middle 20px gutter binds — and it binds before the 680 cap does,
      // leaving the tablet bench a narrower column than the mockup's 640
      // rather than a wider one.
      expect(await _columnWidthAt(tester, 834), 695 - 2 * 20);
    });

    testWidgets('is held by the shared cap on a desktop', (tester) async {
      // 1440 → 1200 logical, less the 26 gutter each side.
      expect(await _columnWidthAt(tester, 1440), 1148);
    });

    testWidgets('spends only the phone gutter on a phone', (tester) async {
      // 390 → 325 logical; 14 a side, not the shared ladder's 16.
      expect(await _columnWidthAt(tester, 390), 325 - 2 * 14);
    });

    testWidgets('is held by the gutter across the whole tablet band, the '
        'cap never reaching it', (tester) async {
      // The 680 cap cannot bind any more (`AppLayout.homeMaxWidthFor`): at or
      // below the tablet rung the width is at most 716.67 logical, and the
      // 20px gutter each side already leaves 676.67. Asserted at both ends of
      // the band so a rung that moves back shows up here.
      expect(
        await _columnWidthAt(tester, 834),
        closeTo(834 / 1.2 - 2 * 20, .01),
      );
      expect(
        await _columnWidthAt(tester, Breakpoints.tablet * 1.2),
        closeTo(Breakpoints.tablet - 2 * 20, .01),
      );
    });
  });

  group('the stacked create-game rail', () {
    testWidgets('is capped and centred between the two rungs', (tester) async {
      // The band between the tablet and laptop rungs is a real window of
      // 860–980; 920 sits in the middle of it.
      await _columnWidthAt(tester, 920);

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
