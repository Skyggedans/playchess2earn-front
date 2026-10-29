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
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

/// The lobby is the front door for guests too. Taking somebody's game seats
/// the taker at a board under their own account, so a guest pressing Join is
/// sent to sign-in — which brings them back here — rather than to a request the
/// server can only refuse.
Game _game(int index) => Game.defaults().copyWith(
  id: 'g$index',
  creatorNickname: 'player$index',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  createdAt: DateTime.utc(2026, 8, 23, 11),
  position: index + 1,
);

Lobby _page(List<Game> games) => Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: games.lock,
    number: 0,
    totalPages: 1,
    totalElements: games.length,
  ),
);

/// Answers every read with the open games and records an accept, which a guest
/// must never get as far as.
class _GuestRepository implements LobbyRepository {
  _GuestRepository(this._rows);

  final Lobby _rows;
  final accepted = <String>[];

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async => owner == null ? _rows : _page([]);

  @override
  Future<Game> acceptGame(String id, {bool? screenCapable}) async {
    accepted.add(id);

    return _game(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<_GuestRepository> _pump(
  WidgetTester tester, {
  double width = 1100,
}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final updates = StreamController<Game>.broadcast();

  addTearDown(updates.close);

  final rows = _page([_game(0), _game(1)]);
  final repository = _GuestRepository(rows);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SingleChildScrollView(
            child: LobbyBoard(balance: 0, onAddFunds: (_) {}),
          ),
        ),
      ),
      GoRoute(
        path: '/signin',
        builder: (_, state) => Scaffold(
          body: Text('sign-in from ${state.uri.queryParameters['from']}'),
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
        lobbyProvider.overrideWith((ref) => Stream.value(rows)),
        lobbyUpdatesProvider.overrideWith((ref) => updates.stream),
        currentUserProvider.overrideWith((ref) async => null),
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

  return repository;
}

void main() {
  for (final width in const [390.0, 1100.0]) {
    testWidgets(
      'a guest joining at ${width.toInt()}px is sent to sign-in and back',
      (tester) async {
        // 390 is the card list, 1100 the table: two rows, one Join each.
        final repository = await _pump(tester, width: width);
        final join = find.byKey(E2eKeys.lobbyJoin('player0'));

        await tester.ensureVisible(join);
        await tester.pump();

        await tester.tap(join);
        await tester.pumpAndSettle();

        expect(find.text('sign-in from /'), findsOneWidget);
        expect(repository.accepted, isEmpty);
      },
    );
  }
}
