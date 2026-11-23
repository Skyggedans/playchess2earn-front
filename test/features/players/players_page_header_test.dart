import 'package:fast_immutable_collections/fast_immutable_collections.dart';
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
import 'package:playchess2earn/src/features/players/presentation/widgets/players_density_toggle.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_filter_rail.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_table.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_top_earners_card.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/quick_match_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/presentation/widgets/search_field.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';
import 'players_fixtures.dart';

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
      const PlayersStats(total: 28, online: 2);

  @override
  Future<PlayersTopEarners> getTopEarners() async =>
      PlayersTopEarners(period: 'week', rows: IList([earner()]));
}

/// The page's header and toolbar at a desktop width (EG-791): four half-empty
/// rows folded into two, and every control that said the same thing twice
/// down to one.
void main() {
  setUpAll(loadBundledFonts);

  Future<void> pumpPage(WidgetTester tester) => pumpAtWidth(
    tester,
    1440,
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

  double centerY(WidgetTester tester, Finder finder) =>
      tester.getCenter(finder).dy;

  testWidgets('the counts must read as one line beside the title, not a card', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('PLAYERS TOTAL'), findsNothing);
    expect(find.textContaining('28 players'), findsOneWidget);
    expect(find.textContaining('2 online'), findsOneWidget);
  });

  testWidgets('the search must sit in the title row', (tester) async {
    await pumpPage(tester);

    final title = find.text('Players').first;
    final search = find.byType(SearchField);

    expect(
      (centerY(tester, search) - centerY(tester, title)).abs(),
      lessThan(24),
    );
    expect(
      tester.getRect(search).bottom,
      lessThan(tester.getRect(find.byType(PlayersFilterRail)).top),
      reason: 'the search is above the rail and the board, not between them',
    );
  });

  testWidgets('the sort must live at the top of the filter rail', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(
      find.descendant(
        of: find.byType(PlayersFilterRail),
        matching: find.text('Total winnings'),
      ),
      findsOneWidget,
    );
    expect(find.text('Total winnings'), findsOneWidget);
  });

  testWidgets('the density toggle must share the category chips\' row', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(
      (centerY(tester, find.byType(PlayersDensityToggle)) -
              centerY(tester, find.text('Classic')))
          .abs(),
      lessThan(8),
    );
  });

  testWidgets('no line may repeat the count above the table', (tester) async {
    await pumpPage(tester);

    expect(find.textContaining('match your filters'), findsNothing);
    expect(find.byType(PlayersTable), findsOneWidget);
  });

  testWidgets('the two cards under the board must end on one line', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(
      tester.getSize(find.byType(QuickMatchCard)).height,
      moreOrLessEquals(
        tester.getSize(find.byType(PlayersTopEarnersCard)).height,
      ),
    );
  });

  testWidgets('each chip group in the rail must sit on one row', (
    tester,
  ) async {
    await pumpPage(tester);

    // "50+" used to wrap onto a line of its own under 5, 10 and 25.
    expect(
      centerY(tester, find.text('50+')),
      moreOrLessEquals(centerY(tester, find.text('5'))),
    );
    expect(
      centerY(tester, find.text('WIM')),
      moreOrLessEquals(centerY(tester, find.text('GM'))),
    );
  });
}
