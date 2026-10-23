import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/grid_cells.dart';
import '../../support/pump_at.dart';

/// The real window at which a logical [rung] is reached: the app lays out
/// inside `GlobalUiScale`, so a rule written against 980 fires at 1176.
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
      // The rung is 680 logical, which the global scale puts at a real 816.
      await _pumpHome(tester, windowFor(680) + 1);

      expect(topRowCount(tester, WhyPlayBlock), 2);
    });

    testWidgets('is one column at the rung itself', (tester) async {
      await _pumpHome(tester, windowFor(680));

      expect(topRowCount(tester, WhyPlayBlock), 1);
    });

    testWidgets('is four columns once past the laptop rung', (tester) async {
      // 980 logical — a real window of 1176.
      await _pumpHome(tester, windowFor(980) + 1);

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
      await _pumpHome(tester, windowFor(460));

      expect(topRowCount(tester, FooterBlock), 2);
    });

    testWidgets('is four columns one pixel above the rung', (tester) async {
      await _pumpHome(tester, windowFor(460) + 1);

      expect(topRowCount(tester, FooterBlock), 4);
    });
  });

  group('the hero and the create-game rail', () {
    // `design/homepage.css:644-648` — the grid stacks and the hero centres only
    // at ≤980 logical, which the global scale puts at a real 1176.
    testWidgets('stack on the tablet bench', (tester) async {
      await _pumpHome(tester, 834);

      final hero = tester.getTopLeft(find.byType(HeroBlock));
      final rail = tester.getTopLeft(find.byType(CreateGameForm));

      expect(rail.dx, hero.dx);
    });

    testWidgets('sit side by side just past the laptop rung', (tester) async {
      await _pumpHome(tester, windowFor(980) + 1);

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
