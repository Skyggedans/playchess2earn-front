import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/data/mappers/players_mapper.dart';
import 'package:playchess2earn/src/features/players/data/models/players.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/players/integration/pages.dart';
import 'package:playchess2earn/src/features/players/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';
import 'players_fixtures.dart';

class _StubRepository implements PlayersRepository {
  _StubRepository(this._stats);

  final PlayersStats _stats;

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
      totalElements: 1,
      content: IList([player(id: 1, nickname: 'zugzwang_zoe')]),
      number: 0,
      sorting: null,
    ),
  );

  @override
  Future<PlayersStats> getStats() async => _stats;

  @override
  Future<PlayersTopEarners> getTopEarners() async =>
      PlayersTopEarners(period: 'week', rows: IList([earner()]));
}

/// The players header's counts line (EG-802): how many are here, how many of
/// them are on the site, how many boards are running and how many games wait
/// in the lobby — with "N online" the way into the Online filter, whose list
/// that number now counts exactly.
void main() {
  setUpAll(loadBundledFonts);

  const full = PlayersStats(
    total: 29,
    online: 2,
    gamesPlaying: 3,
    lobbyOpen: 1,
  );

  Future<ProviderContainer> pumpPage(
    WidgetTester tester, {
    double width = 1440,
    PlayersStats stats = full,
    bool isSignedIn = false,
  }) async {
    late ProviderContainer container;

    await pumpAtWidth(
      tester,
      width,
      Consumer(
        builder: (context, ref, _) {
          container = ProviderScope.containerOf(context);

          return const PlayersPage();
        },
      ),
      height: 3000,
      scope: (shell) => ProviderScope(
        overrides: [
          playersRepositoryProvider.overrideWithValue(_StubRepository(stats)),
          currentUserProvider.overrideWith(
            (ref) async =>
                isSignedIn ? const User(id: 7, nickname: 'winged004') : null,
          ),
        ],
        child: shell,
      ),
    );

    return container;
  }

  group('the wire', () {
    test('a server without the new counts maps them to null', () {
      final stats = playersStatsModelToEntity(
        PlayersStatsModel.fromJson({'total': 29, 'online': 2}),
      );

      expect(stats.total, 29);
      expect(stats.online, 2);
      expect(stats.gamesPlaying, isNull);
      expect(stats.lobbyOpen, isNull);
    });

    test('the games playing and the open lobby games survive the mapping', () {
      final stats = playersStatsModelToEntity(
        PlayersStatsModel.fromJson({
          'total': 29,
          'online': 2,
          'gamesPlaying': 3,
          'lobbyOpen': 1,
        }),
      );

      expect(stats.gamesPlaying, 3);
      expect(stats.lobbyOpen, 1);
    });
  });

  testWidgets('the header must say players, online, playing and in lobby', (
    tester,
  ) async {
    await pumpPage(tester);

    expect(find.text('29 players'), findsOneWidget);
    expect(find.text('2 online'), findsOneWidget);
    expect(find.text('3 games playing'), findsOneWidget);
    expect(find.text('1 in lobby'), findsOneWidget);
  });

  testWidgets('a single running board must read in the singular', (
    tester,
  ) async {
    await pumpPage(
      tester,
      stats: const PlayersStats(
        total: 29,
        online: 2,
        gamesPlaying: 1,
        lobbyOpen: 0,
      ),
    );

    expect(find.text('1 game playing'), findsOneWidget);
    expect(find.text('0 in lobby'), findsOneWidget);
  });

  testWidgets('counts an older server does not send must not be shown', (
    tester,
  ) async {
    await pumpPage(tester, stats: const PlayersStats(total: 29, online: 2));

    expect(find.text('29 players'), findsOneWidget);
    expect(find.text('2 online'), findsOneWidget);
    expect(find.textContaining('playing'), findsNothing);
    expect(find.textContaining('in lobby'), findsNothing);
  });

  testWidgets('tapping the online count must turn the Online filter on', (
    tester,
  ) async {
    final container = await pumpPage(tester);

    expect(
      container.read(playersFilterSelectionProvider).status,
      PlayerStatusFilter.all,
    );

    await tester.tap(find.text('2 online'));
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      container.read(playersFilterSelectionProvider).status,
      PlayerStatusFilter.online,
    );
  });

  group('a guest (EG-826)', () {
    const quiet = PlayersStats(
      total: 29,
      online: 0,
      gamesPlaying: 0,
      lobbyOpen: 1,
    );

    // The server counts only the players whose presence the viewer may see,
    // and nearly everybody shows it to friends alone, so a signed-out
    // visitor's "0 online" says nothing about who is here.
    testWidgets('a zero online count must not be shown to a guest', (
      tester,
    ) async {
      await pumpPage(tester, stats: quiet);

      expect(find.text('0 online'), findsNothing);
      expect(find.text('29 players'), findsOneWidget);
      expect(find.text('0 games playing'), findsOneWidget);
      expect(find.text('1 in lobby'), findsOneWidget);
    });

    testWidgets('a guest must still see an online count above zero', (
      tester,
    ) async {
      await pumpPage(tester);

      expect(find.text('2 online'), findsOneWidget);
    });

    testWidgets('a signed-in viewer must still see a zero online count', (
      tester,
    ) async {
      await pumpPage(tester, stats: quiet, isSignedIn: true);

      expect(find.text('0 online'), findsOneWidget);
    });
  });

  testWidgets('no count may begin a wrapped line with a separator', (
    tester,
  ) async {
    await pumpPage(
      tester,
      width: 390,
      stats: const PlayersStats(
        total: 1308096,
        online: 308096,
        gamesPlaying: 12045,
        lobbyOpen: 3021,
      ),
    );

    expect(
      find.descendant(
        of: find.byType(PlayersLiveCounts),
        matching: find.textContaining('·'),
      ),
      findsNothing,
    );
  });

  for (final width in [390.0, 320.0]) {
    testWidgets('at $width every count must be on screen and whole', (
      tester,
    ) async {
      await pumpPage(
        tester,
        width: width,
        stats: const PlayersStats(
          total: 1308096,
          online: 308096,
          gamesPlaying: 12045,
          lobbyOpen: 3021,
        ),
      );

      expect(tester.takeException(), isNull);

      for (final text in [
        '1,308,096 players',
        '308,096 online',
        '12,045 games playing',
        '3,021 in lobby',
      ]) {
        final finder = find.text(text);

        expect(finder, findsOneWidget, reason: text);
        expect(tester.getRect(finder).right, lessThanOrEqualTo(width));
        expect(
          tester.renderObject<RenderParagraph>(finder).didExceedMaxLines,
          isFalse,
          reason: '$text is cut off',
        );
      }
    });
  }
}
