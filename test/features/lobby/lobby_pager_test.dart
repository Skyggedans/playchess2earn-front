import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_game_card.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

import '../../support/patrol_config.dart';

Game _game(int index) => Game.defaults().copyWith(
  id: 'g$index',
  creatorNickname: 'player$index',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  createdAt: DateTime.utc(2026, 8, 23, 11),
  position: index + 1,
);

/// Page 2 of 3, sixteen rows on it, forty-five games in the waiting list.
Lobby _lobby({
  int number = 1,
  int rowCount = 16,
  int totalPages = 3,
  int totalElements = 45,
}) => Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: List.generate(rowCount, _game).lock,
    number: number,
    totalPages: totalPages,
    totalElements: totalElements,
  ),
);

class _StaticRepository implements LobbyRepository {
  _StaticRepository(this._lobby);

  final Lobby _lobby;
  int? lastPageNumber;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async {
    // The board's own read, not the side reads behind the your-position strip
    // and the boost pricing: those ask for page zero unconditionally and would
    // overwrite the number under test. The board is the only one that carries a
    // filter — the others deliberately ask the whole list.
    if (filter != null) {
      lastPageNumber = pageNumber;
    }

    return _lobby;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// The board over [lobby], and the repository it reads. The Awaiting column
/// ticks every second, so this is a clock screen: actions pump one frame and
/// the test pumps whatever else it needs.
Future<(PatrolTester, _StaticRepository)> _pump(
  WidgetTester tester, {
  Lobby? lobby,
  double width = 1100,
}) async {
  final $ = PatrolTester(tester: tester, config: clockScreenConfig);

  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final page = lobby ?? _lobby();
  final repository = _StaticRepository(page);

  await $.pumpWidget(
    ProviderScope(
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        lobbyRepositoryProvider.overrideWith((ref) => repository),
        lobbyProvider.overrideWith((ref) => Stream.value(page)),
        currentUserProvider.overrideWith((ref) async => null),
        // An empty lobby asks how many players are online; the real provider
        // goes to the network and re-arms a timer.
        playersStatsProvider.overrideWith(
          (ref) async => const PlayersStats(total: 40, online: 1),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: LobbyBoard(balance: 100, onAddFunds: (_) {}),
            ),
          ),
        ),
      ),
    ),
  );

  await $.pump(const Duration(milliseconds: 100));

  return ($, repository);
}

/// A page number in the pager, not a rank in a row.
Finder _pagerButton(String label) =>
    find.descendant(of: find.byType(PagerButton), matching: find.text(label));

void main() {
  final board = t.lobby.board;

  testWidgets('the range and the total describe the same population', (
    tester,
  ) async {
    // "Showing 17–32 of 45" — all three page-absolute. The old pager took its
    // "to" from the rows left after a client-side chip, so with a filter on it
    // described a slice of a page as a slice of the lobby.
    final ($, _) = await _pump(tester);

    expect($(board.showing(from: 17, to: 32, total: 45)), findsOneWidget);
  });

  testWidgets('an empty lobby counts from zero, not from one', (tester) async {
    final ($, _) = await _pump(tester, lobby: _lobby(number: 0, rowCount: 0));

    expect($(board.showing(from: 0, to: 0, total: 45)), findsOneWidget);
  });

  testWidgets('the pages are named, not just the one you are on', (
    tester,
  ) async {
    final ($, _) = await _pump(tester);

    // Scoped to the pager: a row's rank is drawn as a bare number too.
    for (final page in ['1', '2', '3']) {
      expect($(_pagerButton(page)), findsOneWidget);
    }
  });

  testWidgets('one page is not a pager', (tester) async {
    // "Showing 1–3 of 3" beside a lone "1" button describes a choice nobody
    // has. The mockup only ever draws the pager over three pages.
    final ($, _) = await _pump(
      tester,
      lobby: _lobby(number: 0, rowCount: 3, totalPages: 1, totalElements: 3),
    );

    expect($(PagerButton), findsNothing);
    expect(
      find.textContaining(board.showing(from: 1, to: 3, total: 3)),
      findsNothing,
    );
  });

  testWidgets('an empty lobby draws no chips and no pager', (tester) async {
    // `design/home-lobby.jsx:206-221` returns a different tree entirely: the
    // filter row and the pager describe rows, and there are none.
    final ($, _) = await _pump(
      tester,
      lobby: _lobby(number: 0, rowCount: 0, totalPages: 0, totalElements: 0),
    );

    expect($(PagerButton), findsNothing);
    expect($(AppFilterChip), findsNothing);
    expect($(board.liveUpdates), findsOneWidget);
    expect($(board.gamesWaiting(count: 0)), findsNothing);
  });

  testWidgets('an empty lobby is bare on a desktop too', (tester) async {
    // The bare tree is a property of the lobby, not of how wide the header is.
    // Guarding only the stacked branch left a desktop showing "Sort: Newest"
    // and a filter gear over nothing, with the table's column names above it.
    final ($, _) = await _pump(
      tester,
      lobby: _lobby(number: 0, rowCount: 0, totalPages: 0, totalElements: 0),
      width: 1400,
    );

    expect($(board.sortPrefix), findsNothing);
    expect(find.byTooltip(board.filterButton), findsNothing);
    expect($(board.colPlayer), findsNothing);
  });

  group("each row's Join is keyed by the creator's nickname", () {
    for (final (layout, width) in [
      (LobbyTable, 1100.0),
      (LobbyGameCard, 400.0),
    ]) {
      testWidgets('in the $layout', (tester) async {
        final ($, _) = await _pump(tester, width: width);

        expect($(layout), findsWidgets);

        // The e2e test's own expression: the row is found by the nickname
        // and scrolled into view, the last of sixteen included — in steps
        // longer than the default, which run out on sixteen cards.
        for (final index in [0, 15]) {
          final join = await $(
            E2eKeys.lobbyJoin('player$index'),
          ).scrollTo(step: 300);

          expect(join.$(board.join), findsOneWidget);
          expect(join.visible, isTrue);
        }
      });
    }
  });

  testWidgets('two waiting games of one creator share the key, not a crash', (
    tester,
  ) async {
    // The rows are siblings; their Join buttons are not, so the same key on
    // both is two matches for the finder rather than a duplicate-key error.
    final twins = Lobby(
      filteredTopic: '/topic/lobby/filter/test',
      page: domain.Page<Game, LobbySorting>(
        content: [
          _game(0).copyWith(creatorNickname: 'twin'),
          _game(1).copyWith(creatorNickname: 'twin'),
        ].lock,
        number: 0,
        totalPages: 1,
        totalElements: 2,
      ),
    );

    final ($, _) = await _pump(tester, lobby: twins);

    expect($.tester.takeException(), isNull);
    expect($(E2eKeys.lobbyJoin('twin')), findsNWidgets(2));
  });

  testWidgets('tapping a number asks for that page', (tester) async {
    final ($, repository) = await _pump(tester);

    await $(_pagerButton('3')).tap();
    await $.pump(const Duration(milliseconds: 100));

    expect(repository.lastPageNumber, 2);
  });

  testWidgets('the page you are on is not a link to itself', (tester) async {
    final ($, repository) = await _pump(tester);

    await $(_pagerButton('2')).tap();
    await $.pump(const Duration(milliseconds: 100));

    // Only the build's own fetch, never a second one for the same page.
    expect(repository.lastPageNumber, 0);
  });
}
