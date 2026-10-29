import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/performance.dart';

import '../../support/bundled_fonts.dart';
import '../../support/grid_cells.dart';
import '../../support/pump_at.dart';

/// The rungs the last measurement found unpinned: `.live-grid`, `.stats-tiles`,
/// `.foot-top` and `.foot-bottom`. `.why-grid` and `.foot-cols` live in
/// `home_columns_test`; this file is the rest of the ladder.
///
/// Widths are **window** widths.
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

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zoe');

GameState _game(String id) => GameState(
  id: id,
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  receivedAt: DateTime(2026, 8, 23),
);

UserPerformance _performance() => UserPerformance(
  userId: 7,
  period: .week,
  windowStart: DateTime.utc(2026, 8, 17),
  windowEnd: DateTime.utc(2026, 8, 24),
  net: 124.5,
  previousNet: 105,
  netPct: 18,
  games: 42,
  wins: 26,
  losses: 14,
  draws: 2,
  ratingDelta: 38,
  rating: 1263,
  currentWinStreak: 4,
  bestWinStreak: 7,
  biggestWin: 50,
  chart: [PerformanceBucket(startAt: DateTime.utc(2026, 8, 17), net: 22)],
);

Future<void> _pumpLive(
  WidgetTester tester,
  double width, {
  List<GameState>? games,
}) => pumpAtWidth(
  tester,
  width,
  const SingleChildScrollView(child: LiveBlock()),
  scope: (shell) => ProviderScope(
    overrides: [
      liveGamesProvider.overrideWith(
        (ref) =>
            Stream.value(IList(games ?? [_game('a'), _game('b'), _game('c')])),
      ),
      watchPulseProvider.overrideWith(
        (ref) => const Stream<WatchPulse>.empty(),
      ),
    ],
    child: shell,
  ),
);

Future<void> _pumpStats(WidgetTester tester, double width) async {
  await pumpAtWidth(
    tester,
    width,
    const SingleChildScrollView(child: StatsBlock()),
    scope: (shell) => ProviderScope(
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) async => _viewer),
        userPerformanceProvider.overrideWith(
          (ref, args) async => _performance(),
        ),
      ],
      child: shell,
    ),
  );

  // The session resolves first and the panel asks only then.
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _pumpFooter(WidgetTester tester, double width) => pumpAtWidth(
  tester,
  width,
  const SingleChildScrollView(child: FooterBlock()),
);

final Finder _liveGrid = find.descendant(
  of: find.byType(LiveBlock),
  matching: find.byType(SteppedColumns),
);

void main() {
  // The rungs are logical widths, and dividing the ladder by the zoom made
  // every one of them ~17% narrower than the space this file used to pump.
  // The placeholder face's digits run almost twice as wide as Lato's, so the
  // scoreboard's rating row overflows here while the shipping one fits with
  // room to spare — measure the type the app actually draws (EG-632).
  setUpAll(loadBundledFonts);

  group('.live-grid', () {
    // `design/homepage.css:637,665` — 3 up, 2 at ≤1180, 1 at ≤860.
    testWidgets('is a single column at the tablet rung', (tester) async {
      await _pumpLive(tester, windowFor(Breakpoints.tablet));

      expect(topRowCount(tester, LiveBlock), 1);
    });

    testWidgets('is two columns above it', (tester) async {
      await _pumpLive(tester, windowFor(Breakpoints.tablet) + 1);

      expect(topRowCount(tester, LiveBlock), 2);
    });

    testWidgets('earns its third column past the wide rung', (tester) async {
      await _pumpLive(tester, windowFor(Breakpoints.wide) + 1);

      expect(topRowCount(tester, LiveBlock), 3);
    });

    testWidgets('a lone game keeps to one of the three tracks', (tester) async {
      // What a variant chip leaves behind. `repeat(3, 1fr)` keeps its tracks
      // and the remaining card stays a third of the row wide instead of
      // stretching across a grid it is the only member of.
      await _pumpLive(
        tester,
        windowFor(Breakpoints.wide) + 1,
        games: [_game('a')],
      );

      // Both rects are read in the window's own pixels, where the two 16px
      // gaps between the tracks are scaled along with everything else.
      final row = tester.getRect(_liveGrid).width;
      final gaps = 2 * 16 * GlobalUiScale.factor;

      expect(
        gridCells(tester, LiveBlock).single.width,
        closeTo((row - gaps) / 3, 0.5),
      );
    });

    testWidgets('and its tracks are asked to stretch', (tester) async {
      // `display: grid` (`design/homepage.css:442`) stretches its tracks. The
      // flag rather than two measured heights: every line on this card
      // ellipsizes, so two cards of one width come out the same height whether
      // the row stretches or not, and the measurement would hold either way.
      await _pumpLive(tester, windowFor(Breakpoints.wide) + 1);

      expect(tester.widget<SteppedColumns>(_liveGrid).isStretched, isTrue);
    });
  });

  group('.stats-tiles', () {
    // `design/homepage.css:718` — 2 up, 1 at ≤460.
    testWidgets('is a single column at the tiny-phone rung', (tester) async {
      await _pumpStats(tester, windowFor(Breakpoints.tinyPhone));

      expect(topRowCount(tester, StatsBlock), 1);
    });

    testWidgets('pairs up one pixel above it', (tester) async {
      await _pumpStats(tester, windowFor(Breakpoints.tinyPhone) + 1);

      expect(topRowCount(tester, StatsBlock), 2);
    });

    testWidgets('and each pair shares the taller tile\'s height', (
      tester,
    ) async {
      // `1fr 1fr` (`design/homepage.css:574`) stretches; the footers under the
      // values are not the same length, so without it the row is ragged.
      await _pumpStats(tester, 1440);

      final cells = gridCells(tester, StatsBlock);

      expect(cells[1].height, cells[0].height);
      expect(cells[3].height, cells[2].height);
    });
  });

  group('.foot-top', () {
    // `design/homepage.css:655` — the brand and the link columns stack at ≤980.
    Finder links() => find.descendant(
      of: find.byType(FooterBlock),
      matching: find.byType(SteppedColumns),
    );

    testWidgets('stacks the links under the brand at the rung', (tester) async {
      await _pumpFooter(tester, windowFor(Breakpoints.laptop));

      // Stacked, the link grid starts at the footer's own left edge.
      expect(tester.getTopLeft(links()).dx, lessThan(60));
    });

    testWidgets('puts them side by side above it', (tester) async {
      await _pumpFooter(tester, windowFor(Breakpoints.laptop) + 1);

      // Beside the brand, so it begins well into the row.
      expect(tester.getTopLeft(links()).dx, greaterThan(200));
    });
  });

  group('.foot-bottom', () {
    // `design/homepage.css:711` — the copyright and the payment badges go to a
    // column at ≤680.
    // Vertical overlap, not a shared edge: the copyright can wrap to two lines
    // beside the badges, and the badges sit after two payment marks inside
    // their own row — so neither a shared top nor a shared left survives both
    // branches. Whether the two boxes overlap vertically does.
    testWidgets('drops the badges below the copyright at the rung', (
      tester,
    ) async {
      // `.foot-bottom`'s 680 is real pixels; `_stackBelow` holds it over the
      // zoom, so the window at the rung is 680 itself.
      await _pumpFooter(tester, 680);

      final line = tester.getRect(find.text(t.home.footer.copyright));
      final badges = tester.getRect(find.text(t.home.footer.responsibly));

      expect(badges.top, greaterThanOrEqualTo(line.bottom));
    });

    testWidgets('keeps them on the same line above it', (tester) async {
      await _pumpFooter(tester, 681);

      final line = tester.getRect(find.text(t.home.footer.copyright));
      final badges = tester.getRect(find.text(t.home.footer.responsibly));

      expect(badges.top, lessThan(line.bottom));
    });
  });
}
