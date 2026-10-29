import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/players/integration/pages.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_filter_rail.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_table.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_top_earners_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/quick_match_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';
import 'players_fixtures.dart';

/// The page at the three widths the design draws it at.
///
/// The window numbers are the design's, and they reach the layout divided by
/// `GlobalUiScale.factor` — which is why they are pumped through the shared
/// helper rather than as raw logical pixels.
class _StubRepository implements PlayersRepository {
  @override
  Future<Players> getPlayers({
    required int pageNumber,
    required int pageSize,
    PlayersSorting? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  }) async => Players(
    page: domain.Page(
      totalPages: 1,
      totalElements: 2,
      content: IList([
        player(id: 1, nickname: 'zugzwang_zoe'),
        player(id: 2, nickname: 'rook_lift'),
      ]),
      number: 0,
      sorting: null,
    ),
  );

  @override
  Future<PlayersStats> getStats() async =>
      const PlayersStats(total: 1308096, online: 308096);

  @override
  Future<PlayersTopEarners> getTopEarners() async =>
      PlayersTopEarners(period: 'week', rows: IList([earner()]));
}

void main() {
  // The narrowest bench is 325 logical once the ladder is divided by the zoom
  // (EG-632), and the placeholder face's digits run almost twice as wide as
  // Lato's — the row overflows by a pixel or five here while the shipping one
  // fits. Measure the type the app actually draws.
  setUpAll(loadBundledFonts);

  Future<void> pumpPage(WidgetTester tester, double window) => pumpAtWidth(
    tester,
    window,
    const PlayersPage(),
    height: 3000,
    scope: (shell) => ProviderScope(
      overrides: [
        playersRepositoryProvider.overrideWithValue(_StubRepository()),
        currentUserProvider.overrideWith((ref) async => null),
      ],
      child: shell,
    ),
  );

  testWidgets(
    'at 1440 the filter rail, the table and the cards are all there',
    (tester) async {
      await pumpPage(tester, 1440);

      expect(tester.takeException(), isNull);

      expect(find.byType(PlayersFilterRail), findsOneWidget);
      expect(find.byType(PlayersTable), findsOneWidget);
      expect(find.byType(PlayerCard), findsNothing);
      // Under the board, not beside it — the panel owns the right column.
      expect(find.byType(QuickMatchCard), findsOneWidget);
      expect(find.byType(PlayersTopEarnersCard), findsOneWidget);
    },
  );

  testWidgets('at the phone rung the rail stacks and the rows become cards', (
    tester,
  ) async {
    await pumpPage(tester, 720);

    expect(tester.takeException(), isNull);

    // A 720 window is the phone rung — 600 logical. The rail wants the tablet
    // rung and is gone well before this; the table's own column has dropped
    // under `_tableMinWidth` by here, so the rows are cards.
    expect(find.byType(PlayersFilterRail), findsNothing);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.byType(PlayerCard), findsNWidgets(2));
    expect(find.byType(QuickMatchCard), findsOneWidget);
  });

  testWidgets('at 560 the cards are still there and nothing overflows', (
    tester,
  ) async {
    await pumpPage(tester, 560);

    expect(find.byType(PlayerCard), findsNWidgets(2));
    expect(find.byType(QuickMatchCard), findsOneWidget);
    expect(find.byType(PlayersTopEarnersCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a card carries the money, which is the point of the screen', (
    tester,
  ) async {
    // The table has a Total won column and the card tier had none — the money
    // simply vanished on a phone until a browser run showed it.
    await pumpPage(tester, 560);

    expect(find.byType(EarnedCell), findsNWidgets(2));
    expect(find.textContaining('184,500'), findsWidgets);
  });

  testWidgets('the narrowest phone drops the money and the heart together', (
    tester,
  ) async {
    // The design's own last resort: the row gives up the money cell and the
    // follow icon rather than overflowing. `PlayerCard` keeps the money only
    // at or above the tiny-phone rung, which a 390 phone is under.
    await pumpPage(tester, 390);

    expect(find.byType(PlayerCard), findsNWidgets(2));
    expect(find.byType(EarnedCell), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the table keeps its full width with the panel open', (
    tester,
  ) async {
    await pumpAtArea(
      tester,
      1076,
      const SizedBox(height: 2000, child: Placeholder()),
    );

    // Guarded by players_layout_budget_test; this only pins that the helper
    // itself reports the width the arithmetic assumes.
    expect(tester.getSize(find.byType(Placeholder)).width, 1076);
  });
}
