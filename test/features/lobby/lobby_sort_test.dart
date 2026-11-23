import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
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

/// A lobby with something in it. The sort control is only offered over rows
/// there is a point in ordering — an empty lobby draws the bare head — so this
/// test about a dropdown needs a board that is not empty.
final _lobby = Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: [Game.defaults().copyWith(id: 'g1', creatorNickname: 'p1')].lock,
    number: 0,
    totalPages: 1,
    totalElements: 1,
  ),
);

/// Records what ordering the controller asked the backend for. Only [getGames]
/// is reachable in these tests; anything else is a bug in the test, not a
/// silently-empty answer.
class _RecordingRepository implements LobbyRepository {
  LobbySorting? lastSorting;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async {
    // Only the board's read: the your-position and top-of-list reads pass no
    // sorting at all, and recording them would erase the pick under test. The
    // board is the one that carries a filter.
    if (filter != null) {
      lastSorting = sorting;
    }

    return _lobby;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<_RecordingRepository> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1100, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final repository = _RecordingRepository();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // Constructible without a network: the use case is served from the
        // recording repository, so no request is ever issued.
        authorizedDioProvider.overrideWith((ref) => Dio()),
        lobbyRepositoryProvider.overrideWith((ref) => repository),
        // The board renders off the merged stream; overriding it keeps STOMP
        // out of a test about a dropdown.
        // The header's live strip asks for the players counts; the real
        // provider goes to the network and re-arms a timer (EG-802).
        playersStatsProvider.overrideWith(
          (ref) async => const PlayersStats(total: 0, online: 0),
        ),
        lobbyProvider.overrideWith((ref) => Stream.value(_lobby)),
        currentUserProvider.overrideWith((ref) async => null),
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

  return repository;
}

void main() {
  final board = t.lobby.board;

  group('the sort control', () {
    testWidgets('names the ordering that is actually in effect', (
      tester,
    ) async {
      await _pump(tester);

      // It used to read "Last update" while sending no sort at all.
      expect(find.text(board.sortNewest), findsOneWidget);
    });

    testWidgets('opens a menu — it used to be a painted dropdown', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text(board.sortNewest));
      await tester.pumpAndSettle();

      expect(find.text(board.sortLongestWaiting), findsOneWidget);
      expect(find.text(board.sortHighestStake), findsOneWidget);
      expect(find.text(board.sortBestReputation), findsOneWidget);
    });

    testWidgets('says boosted games outrank the choice', (tester) async {
      await _pump(tester);

      await tester.tap(find.text(board.sortNewest));
      await tester.pumpAndSettle();

      // The backend orders by commission first and appends this after it, so
      // the menu must not imply the list follows the pick alone.
      expect(find.text(board.sortBoostedFirst), findsOneWidget);
    });

    testWidgets('a pick reaches the backend as a real sort', (tester) async {
      final repository = await _pump(tester);

      await tester.tap(find.text(board.sortNewest));
      await tester.pumpAndSettle();

      await tester.tap(find.text(board.sortHighestStake));
      await tester.pumpAndSettle();

      // sortBy awaits the controller's future before refetching, so the second
      // request lands a microtask after the menu has already closed.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(repository.lastSorting, LobbySorting.bet);
      expect(find.text(board.sortHighestStake), findsOneWidget);
    });
  });

  group('LobbySorting', () {
    test('reaches reputation through the creator, not the game', () {
      // 'reputation' alone is not a LobbyGame property: the backend answers
      // 400 with UnknownPathException. Verified against the running service.
      expect(LobbySorting.reputation.field, 'creator.reputation');
    });

    test('carries a direction, since Spring defaults to ascending', () {
      expect(LobbySorting.bet.query, 'bet,desc');
      expect(LobbySorting.reputation.query, 'creator.reputation,desc');
      expect(LobbySorting.newest.query, 'createdAt,desc');
      // The oldest-first read of the same column — "longest waiting".
      expect(LobbySorting.awaiting.query, 'createdAt,asc');
    });
  });
}
