import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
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
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Creating a game no longer walks the player to the board, so the lobby owes
/// them both ways in: one they take when they want it, and one it takes for
/// them the moment an opponent sits down — the first-move deadline (EG-492)
/// starts then, and it is 30 seconds long.
const _me = 'winged004';

Game _game(int index, {String? nickname, int? position}) =>
    Game.defaults().copyWith(
      id: 'g$index',
      creatorNickname: nickname ?? 'player$index',
      bet: Money.fromNum(10, isoCode: 'USDT'),
      createdAt: DateTime.utc(2026, 8, 23, 11),
      position: position ?? index + 1,
    );

Lobby _page(List<Game> games, {int totalElements = 45}) => Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: games.lock,
    number: 0,
    totalPages: 1,
    totalElements: totalElements,
  ),
);

/// Answers the board read, the top-of-list read and the my-game read apart —
/// the my-game read is the only one that names an owner.
class _ThreeReadRepository implements LobbyRepository {
  _ThreeReadRepository({required this.rows, required this.mine});

  final Lobby rows;
  final Lobby mine;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async => owner == null ? rows : mine;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<StreamController<Game>> _pump(
  WidgetTester tester, {
  double width = 1100,
}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final updates = StreamController<Game>.broadcast();

  addTearDown(updates.close);

  final rows = _page([
    _game(0),
    _game(1),
    _game(19, nickname: _me, position: 20),
  ]);

  final repository = _ThreeReadRepository(
    rows: rows,
    mine: _page([_game(19, nickname: _me, position: 20)], totalElements: 1),
  );

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SingleChildScrollView(
            child: LobbyBoard(balance: 100, onAddFunds: (_) {}),
          ),
        ),
      ),
      GoRoute(
        path: '/:id',
        builder: (_, state) =>
            Scaffold(body: Text('the board of ${state.pathParameters['id']}')),
      ),
    ],
  );

  addTearDown(router.dispose);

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
        lobbyProvider.overrideWith((ref) => Stream.value(rows)),
        lobbyUpdatesProvider.overrideWith((ref) => updates.stream),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 7, nickname: _me),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));

  return updates;
}

void main() {
  testWidgets('your strip opens the board of the game you posted', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text(t.lobby.board.openBoard));
    await tester.pumpAndSettle();

    expect(find.text('the board of g19'), findsOneWidget);
  });

  testWidgets('an opponent taking your game takes you to the board', (
    tester,
  ) async {
    // The 30-second first-move deadline starts the moment the game is
    // accepted, so a player waiting in the lobby cannot be left to notice a
    // notification: their own board has to come to them.
    final updates = await _pump(tester);

    updates.add(
      _game(19, nickname: _me, position: 20).copyWith(status: .accepted),
    );

    await tester.pumpAndSettle();

    expect(find.text('the board of g19'), findsOneWidget);
  });

  for (final width in const [320.0, 360.0, 560.0, 700.0, 1100.0]) {
    testWidgets('the strip still fits a ${width.toInt()}px window', (
      tester,
    ) async {
      // The way to the board is a third thing on a strip that already carried
      // a rank and a Boost, and the narrow branch stacks them under the game
      // it is about.
      await _pump(tester, width: width);

      expect(tester.takeException(), isNull);
      expect(find.text(t.lobby.board.openBoard), findsOneWidget);
    });
  }

  testWidgets('somebody else\'s game being taken leaves you where you are', (
    tester,
  ) async {
    final updates = await _pump(tester);

    updates.add(_game(0).copyWith(status: .accepted));

    await tester.pumpAndSettle();

    expect(find.textContaining('the board of'), findsNothing);
  });
}
