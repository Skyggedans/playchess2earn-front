import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/grid_cells.dart';
import '../../support/pump_at.dart';

/// The real window at which a **logical** [rung] is reached.
///
/// The app lays out inside `GlobalUiScale`, so a logical rung is reached at
/// `rung * factor` real pixels. Since the ladder became the mockups' own
/// numbers over that same factor (EG-632), the answer for a `Breakpoints` rung
/// is the mockup's number back again: `windowFor(Breakpoints.laptop)` is 980.
///
/// Pass a logical width — a `Breakpoints` rung, or a local constant already
/// divided by the zoom. A number lifted straight from a CSS rule is *already*
/// a real one: pass it as the window and do not convert it twice.
double windowFor(double rung) => rung * GlobalUiScale.factor;

Future<void> _pumpHome(WidgetTester tester, double width) => pumpAtWidth(
  tester,
  width,
  const HomePage(),
  scope: (shell) => ProviderScope(
    overrides: [currentUserProvider.overrideWith((ref) async => null)],
    child: shell,
  ),
);

void main() {
  group('.why-grid', () {
    // `design/homepage.css:650` — two columns at ≤980; `:701` — one at ≤680.
    testWidgets('is a single column on a phone', (tester) async {
      await _pumpHome(tester, 390);

      expect(topRowCount(tester, WhyPlayBlock), 1);
    });

    testWidgets('is two columns on the tablet bench', (tester) async {
      // The bench the whole `home-resp` screen exists for. The column here is
      // 680 wide, which is what made an area-measured rung pick one.
      await _pumpHome(tester, 834);

      expect(topRowCount(tester, WhyPlayBlock), 2);
    });

    testWidgets('is two columns one pixel past the single-column rung', (
      tester,
    ) async {
      // `.why-grid`'s 680 is a real-pixel CSS number, and `_singleColumnBelow`
      // holds it over the zoom — so the window that just clears it is 681.
      await _pumpHome(tester, 681);

      expect(topRowCount(tester, WhyPlayBlock), 2);
    });

    testWidgets('is one column at the rung itself', (tester) async {
      await _pumpHome(tester, 680);

      expect(topRowCount(tester, WhyPlayBlock), 1);
    });

    testWidgets('is four columns once past the laptop rung', (tester) async {
      await _pumpHome(tester, windowFor(Breakpoints.laptop) + 1);

      expect(topRowCount(tester, WhyPlayBlock), 4);
    });

    testWidgets('stays four columns on a desktop', (tester) async {
      await _pumpHome(tester, 1440);

      expect(topRowCount(tester, WhyPlayBlock), 4);
    });
  });

  group('.foot-cols', () {
    // `design/homepage.css:719` — two columns at ≤460, four above.
    testWidgets('pairs up on a small phone', (tester) async {
      await _pumpHome(tester, windowFor(Breakpoints.tinyPhone));

      expect(topRowCount(tester, FooterBlock), 2);
    });

    testWidgets('is four columns one pixel above the rung', (tester) async {
      await _pumpHome(tester, windowFor(Breakpoints.tinyPhone) + 1);

      expect(topRowCount(tester, FooterBlock), 4);
    });
  });

  group('the hero and the create-game rail', () {
    // `design/homepage.css:644-648` — the grid stacks and the hero centres only
    // at or below the laptop rung, which is a real window of 980.
    testWidgets('stack on the tablet bench', (tester) async {
      await _pumpHome(tester, 834);

      final hero = tester.getTopLeft(find.byType(HeroBlock));
      final rail = tester.getTopLeft(find.byType(CreateGameForm));

      expect(rail.dx, hero.dx);
    });

    testWidgets('sit side by side just past the laptop rung', (tester) async {
      await _pumpHome(tester, windowFor(Breakpoints.laptop) + 1);

      final rail = tester.getTopLeft(find.byType(CreateGameForm));
      final lobby = tester.getTopLeft(find.byType(LobbyBoard));

      expect(lobby.dx, greaterThan(rail.dx));
      expect(lobby.dy, rail.dy);
    });
  });

  group('stretched rows', () {
    // Both grids are `display: grid` (`design/homepage.css:428,624`), whose
    // tracks are `align-items: stretch` — a row of cards shares the tallest
    // card's height. Ours ended wherever each card's own copy ran out.
    testWidgets('.why-grid cards all reach the tallest card', (tester) async {
      await _pumpHome(tester, 1440);

      final heights = gridCells(
        tester,
        WhyPlayBlock,
      ).map((cell) => cell.height).toSet();

      expect(heights, hasLength(1));
    });

    testWidgets('.foot-cols link columns all reach the longest', (
      tester,
    ) async {
      await _pumpHome(tester, 1440);

      final heights = gridCells(
        tester,
        FooterBlock,
      ).map((cell) => cell.height).toSet();

      expect(heights, hasLength(1));
    });
  });
}
