import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/lobby/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/pump_at.dart';

/// How many grid cells share the top row of the [SteppedColumns] inside [block].
///
/// Column counts were the one thing about the home blocks nothing asserted, and
/// that is exactly where the ladder went wrong: `.why-grid` drew a single
/// column across the whole 681–860 band because its rung was read against the
/// content column rather than the viewport. The cells are the `Wrap`'s own
/// children, so counting the ones that share a `dy` states the rule the CSS
/// states.
int _topRowCount(WidgetTester tester, Type block) {
  final wrap = find
      .descendant(
        of: find.descendant(
          of: find.byType(block),
          matching: find.byType(SteppedColumns),
        ),
        matching: find.byType(Wrap),
      )
      .first;

  final tops = tester
      .widget<Wrap>(wrap)
      .children
      .map((cell) => tester.getTopLeft(find.byWidget(cell)).dy)
      .toList();

  final first = tops.first;

  return tops.where((dy) => (dy - first).abs() < 0.5).length;
}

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

      expect(_topRowCount(tester, WhyPlayBlock), 1);
    });

    testWidgets('is two columns on the tablet bench', (tester) async {
      // The bench the whole `home-resp` screen exists for. The column here is
      // 680 wide, which is what made an area-measured rung pick one.
      await _pumpHome(tester, 834);

      expect(_topRowCount(tester, WhyPlayBlock), 2);
    });

    testWidgets('is two columns one pixel past the single-column rung', (
      tester,
    ) async {
      // The rung is 680 logical, which the global scale puts at a real 816.
      await _pumpHome(tester, windowFor(680) + 1);

      expect(_topRowCount(tester, WhyPlayBlock), 2);
    });

    testWidgets('is one column at the rung itself', (tester) async {
      await _pumpHome(tester, windowFor(680));

      expect(_topRowCount(tester, WhyPlayBlock), 1);
    });

    testWidgets('is four columns once past the laptop rung', (tester) async {
      // 980 logical — a real window of 1176.
      await _pumpHome(tester, windowFor(980) + 1);

      expect(_topRowCount(tester, WhyPlayBlock), 4);
    });

    testWidgets('stays four columns on a desktop', (tester) async {
      await _pumpHome(tester, 1440);

      expect(_topRowCount(tester, WhyPlayBlock), 4);
    });
  });

  group('.foot-cols', () {
    // `design/homepage.css:719` — two columns at ≤460, four above.
    testWidgets('pairs up on a small phone', (tester) async {
      await _pumpHome(tester, windowFor(460));

      expect(_topRowCount(tester, FooterBlock), 2);
    });

    testWidgets('is four columns one pixel above the rung', (tester) async {
      await _pumpHome(tester, windowFor(460) + 1);

      expect(_topRowCount(tester, FooterBlock), 4);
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
}
