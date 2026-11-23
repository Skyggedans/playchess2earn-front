import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/boost_panel.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _me = 'winged004';

Game _game(
  int index, {
  String? nickname,
  int? position,
  double commission = 0,
}) => Game.defaults().copyWith(
  id: 'g$index',
  creatorNickname: nickname ?? 'player$index',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  createdAt: DateTime.utc(2026, 8, 23, 11),
  position: position ?? index + 1,
  commission: Money.fromNum(commission, isoCode: 'USDT'),
);

Lobby _page(List<Game> games, {int number = 0, int totalElements = 45}) =>
    Lobby(
      filteredTopic: '/topic/lobby/filter/test',
      page: domain.Page<Game, LobbySorting>(
        content: games.lock,
        number: number,
        totalPages: 3,
        totalElements: totalElements,
      ),
    );

/// Answers the board's read, the top-of-list read and the my-game read apart.
///
/// The board is the only one that carries a filter; the my-game read is the
/// only one that names an owner. That is how the widget tells them apart too.
class _ThreeReadRepository implements LobbyRepository {
  _ThreeReadRepository({
    required this.board,
    required this.top,
    required this.mine,
  });

  final Lobby board;
  final Lobby top;
  final Lobby mine;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async {
    if (owner != null) {
      return mine;
    }

    return filter == null ? top : board;
  }

  /// Where a boost lands the game, as the server would answer it.
  int boostedTo = 3;

  @override
  Future<Game> setCommission(String id, double commission) async =>
      _game(19, nickname: _me, position: boostedTo);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<void> _pump(
  WidgetTester tester,
  _ThreeReadRepository repository, {
  double width = 1100,
}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        lobbyRepositoryProvider.overrideWith((ref) => repository),
        // The header's live strip asks for the players counts; the real
        // provider goes to the network and re-arms a timer (EG-802).
        playersStatsProvider.overrideWith(
          (ref) async => const PlayersStats(total: 0, online: 0),
        ),
        lobbyProvider.overrideWith((ref) => Stream.value(repository.board)),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 7, nickname: _me),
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

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  final board = t.lobby.board;

  /// Page two, holding places 17 to 20 — none of them yours.
  List<Game> otherPage() => [
    for (final index in Iterable<int>.generate(4))
      _game(index + 16, position: index + 17),
  ];

  /// Your game at #20, returned by its own `owner: '@me'` read.
  Lobby myGame() =>
      _page([_game(19, nickname: _me, position: 20)], totalElements: 1);

  /// The real top three, each holding a bid.
  Lobby topThree() => _page([
    _game(0, position: 1, commission: 9),
    _game(1, position: 2, commission: 4),
    _game(2, position: 3, commission: 2),
  ], totalElements: 45);

  testWidgets('your game keeps its strip on a page that does not hold it', (
    tester,
  ) async {
    // It used to be derived from `page.content`, so a game at #20 lost its
    // strip — and the only way to reach Boost — unless you were looking at the
    // page it happened to be on.
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1),
        top: topThree(),
        mine: myGame(),
      ),
    );

    expect(find.text(board.yourGame), findsOneWidget);
    expect(find.textContaining('#20'), findsWidgets);
  });

  testWidgets('the rank is counted against the whole lobby, not the filter', (
    tester,
  ) async {
    // The board's own total describes the filtered set while a row's position
    // is global, so pairing them read "#20 / 6" with a chip on.
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1, totalElements: 6),
        top: topThree(),
        mine: myGame(),
      ),
    );

    expect(find.textContaining('/ 45'), findsOneWidget);
    expect(find.textContaining('/ 6'), findsNothing);
  });

  testWidgets('two waiting games get a strip each', (tester) async {
    // Each one holds its own escrowed stake. The read asked for a single row,
    // so the second game — and the only way to boost it — was invisible: the
    // player saw a strip for whichever of their games was bidding higher and
    // no sign that the other existed.
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1),
        top: topThree(),
        mine: _page([
          _game(19, nickname: _me, position: 20),
          _game(30, nickname: _me, position: 31),
        ], totalElements: 2),
      ),
    );

    expect(find.text(board.yourGame), findsNWidgets(2));
    expect(find.textContaining('#20'), findsWidgets);
    expect(find.textContaining('#31'), findsWidgets);
  });

  testWidgets('boost prices the game whose button was pressed', (tester) async {
    // One shared "is the panel open" flag opened a panel priced for the first
    // game however many games the player had, so boosting the second would
    // have bid on the first.
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1),
        top: topThree(),
        mine: _page([
          _game(19, nickname: _me, position: 20),
          _game(30, nickname: _me, position: 31),
        ], totalElements: 2),
      ),
    );

    await tester.tap(find.text(t.lobby.lobbyGrid.boost).last);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(BoostPanel), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BoostPanel),
        matching: find.textContaining('#31 of'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('boost opens and prices from any page', (tester) async {
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1),
        top: topThree(),
        mine: myGame(),
      ),
    );

    await tester.tap(find.text(t.lobby.lobbyGrid.boost));
    await tester.pump(const Duration(milliseconds: 100));

    // The panel used to render under your own row, so away from that page it
    // had nowhere to go and the button did nothing.
    expect(find.byType(BoostPanel), findsOneWidget);

    // And it priced from the page, so every tier came back unavailable and the
    // panel claimed the game was already at the top of the lobby.
    expect(find.text(t.lobby.boost.topAlready), findsNothing);
    expect(find.text(t.lobby.boost.cannotPrice), findsNothing);
  });

  testWidgets('boost opens from your row before your own read has it', (
    tester,
  ) async {
    // The prod lobby: a game posted seconds ago is on the page — YOU, Boost —
    // while the `owner: '@me'` read came back empty. The panel was built from
    // that read alone, so the button flipped its flag and drew nothing.
    final mine = _game(5, nickname: _me, position: 6);

    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page([...topThree().page.content, mine], totalElements: 6),
        top: topThree(),
        mine: _page(const [], totalElements: 0),
      ),
    );

    await tester.tap(find.text(t.lobby.lobbyGrid.boost));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(BoostPanel), findsOneWidget);
  });

  testWidgets('on a phone the Boost button takes the strip\'s whole width '
      'under the rank', (tester) async {
    // `design/homepage.css:713`: at ≤680 the text and the rank share the top
    // line and Boost runs full width beneath them, where a thumb finds it.
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1),
        top: topThree(),
        mine: myGame(),
      ),
      width: 390,
    );

    final boost = tester.getRect(find.byType(BoostButton));
    final rank = tester.getRect(find.textContaining('#20').first);

    final boardWidth = tester.getSize(find.byType(LobbyBoard)).width;

    // Inside the board's 1 px border, and the strip pads 20 a side.
    expect(boost.width, moreOrLessEquals(boardWidth - 2 - 40, epsilon: 1));
    expect(boost.top, greaterThanOrEqualTo(rank.bottom));
  });

  testWidgets('on a wide board Boost keeps its own size beside the rank', (
    tester,
  ) async {
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1),
        top: topThree(),
        mine: myGame(),
      ),
    );

    expect(tester.getSize(find.byType(BoostButton)).width, lessThan(200));
  });

  testWidgets('a boost confirms the new place out of the whole lobby', (
    tester,
  ) async {
    // `design/home-lobby.jsx:203`: "Boosted! Your game is now #3 of 45". The
    // toast said the place alone, which reads as good news at any size.
    await _pump(
      tester,
      _ThreeReadRepository(
        board: _page(otherPage(), number: 1),
        top: topThree(),
        mine: myGame(),
      ),
    );

    await tester.tap(find.text(t.lobby.lobbyGrid.boost));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(
      find
          .descendant(
            of: find.byType(BoostPanel),
            matching: find.byType(GoldButton),
          )
          .first,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));

    expect(find.textContaining('#3 of 45'), findsOneWidget);
  });
}
