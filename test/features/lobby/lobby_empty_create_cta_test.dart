import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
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
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_empty_state.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

/// Nobody is waiting, and no filter is on.
final _emptyLobby = Lobby(
  filteredTopic: '/topic/lobby/filter/test',
  page: domain.Page<Game, LobbySorting>(
    content: const IListConst<Game>([]),
    number: 0,
    totalPages: 0,
    totalElements: 0,
  ),
);

class _EmptyRepository implements LobbyRepository {
  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async => _emptyLobby;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<void> _pumpState(
  WidgetTester tester, {
  required VoidCallback? onClearFilter,
  required VoidCallback? onCreateGame,
}) => tester.pumpWidget(
  TranslationProvider(
    child: MaterialApp(
      theme: darkTheme,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: AppLocaleUtils.supportedLocales,
      home: Scaffold(
        body: LobbyEmptyState(
          onClearFilter: onClearFilter,
          onCreateGame: onCreateGame,
        ),
      ),
    ),
  ),
);

/// `design/errors-system.jsx:115-116`: the quiet lobby's way out is a gold
/// "create" button. Ours only said "create a game above" and left the viewer to
/// find the form themselves.
void main() {
  final board = t.lobby.board;

  testWidgets('an empty lobby offers a gold button that creates a game', (
    tester,
  ) async {
    var didCreate = false;

    await _pumpState(
      tester,
      onClearFilter: null,
      onCreateGame: () => didCreate = true,
    );

    final button = find.widgetWithText(GoldButton, board.createGame);

    expect(button, findsOneWidget);

    await tester.tap(button);
    await tester.pump();

    expect(didCreate, isTrue);
  });

  testWidgets('a filter that hid every row keeps its own way back instead', (
    tester,
  ) async {
    await _pumpState(tester, onClearFilter: () {}, onCreateGame: () {});

    expect(find.text(board.createGame), findsNothing);
    expect(find.text(board.clearFilter), findsOneWidget);
  });

  testWidgets('the lobby board hands its empty state the way to the form', (
    tester,
  ) async {
    var didCreate = false;

    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authorizedDioProvider.overrideWith((ref) => Dio()),
          lobbyRepositoryProvider.overrideWith((ref) => _EmptyRepository()),
          lobbyProvider.overrideWith((ref) => Stream.value(_emptyLobby)),
          currentUserProvider.overrideWith((ref) async => null),
          playersStatsProvider.overrideWith(
            (ref) async => const PlayersStats(total: 40, online: 12),
          ),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: LobbyBoard(
                  balance: 100,
                  onAddFunds: (_) {},
                  onCreateGame: () => didCreate = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.widgetWithText(GoldButton, board.createGame));
    await tester.pump();

    expect(didCreate, isTrue);
  });
}
