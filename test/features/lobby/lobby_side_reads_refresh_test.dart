import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

/// Counts the two whole-list reads — the viewer's own waiting game and the top
/// rows — apart from the board's filtered page.
class _CountingRepository implements LobbyRepository {
  var ownGameReads = 0;
  var topRowReads = 0;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async {
    if (owner == '@me') {
      ownGameReads++;
    } else if (filter == null) {
      topRowReads++;
    }

    return Lobby(
      filteredTopic: '/topic/lobby/filter/test',
      page: domain.Page<Game, LobbySorting>(
        content: IList([Game.defaults().copyWith(id: 'g1')]),
        number: 0,
        totalPages: 1,
        totalElements: 1,
      ),
    );
  }

  @override
  Future<Game> acceptGame(String id) async =>
      Game.defaults().copyWith(id: id, status: .accepted);

  @override
  Future<Game> createGame(Game game) async => game.copyWith(id: 'g2');

  @override
  Future<void> cancelGame(String id) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<(ProviderContainer, _CountingRepository)> _lobbyOnScreen() async {
  final repository = _CountingRepository();

  final container = ProviderContainer(
    overrides: [lobbyRepositoryProvider.overrideWith((ref) => repository)],
  );

  addTearDown(container.dispose);

  // What the lobby board keeps alive: the board's page and both whole-list
  // reads, each of which watches the controller.
  container
    ..listen(lobbyControllerProvider, (_, _) {})
    ..listen(myWaitingGameProvider, (_, _) {})
    ..listen(lobbyTopRowsProvider, (_, _) {});

  await container.read(lobbyControllerProvider.future);
  await container.read(myWaitingGameProvider.future);
  await container.read(lobbyTopRowsProvider.future);

  return (container, repository);
}

void main() {
  // The web E2E's join: accepting a game invalidated the two reads from inside
  // the controller they depend on, riverpod threw a CircularDependencyError in
  // a debug build after the server had seated the player, and the board caught
  // it as a failed join and never navigated to the game.
  test(
    'accepting a game refreshes the whole-list reads without a cycle',
    () async {
      final (container, repository) = await _lobbyOnScreen();
      final ownBefore = repository.ownGameReads;
      final topBefore = repository.topRowReads;

      final game = await container
          .read(lobbyControllerProvider.notifier)
          .acceptGame('g1');

      expect(game.id, 'g1');

      await container.read(myWaitingGameProvider.future);
      await container.read(lobbyTopRowsProvider.future);

      expect(repository.ownGameReads, ownBefore + 1);
      expect(repository.topRowReads, topBefore + 1);
    },
  );

  // Posting one changes the list the same way an accept does, and the lobby
  // is now where the player stays to read the confirmation: without this the
  // strip that names their place only appeared on the next refetch.
  test('posting a game refreshes them too', () async {
    final (container, repository) = await _lobbyOnScreen();
    final ownBefore = repository.ownGameReads;

    await container
        .read(createGameControllerProvider.notifier)
        .create(Game.defaults());

    await container.read(myWaitingGameProvider.future);

    expect(repository.ownGameReads, ownBefore + 1);
  });

  test('cancelling your game refreshes them the same way', () async {
    final (container, repository) = await _lobbyOnScreen();
    final ownBefore = repository.ownGameReads;

    await container.read(lobbyControllerProvider.notifier).cancelGame('g1');
    await container.read(myWaitingGameProvider.future);

    expect(repository.ownGameReads, ownBefore + 1);
  });
}
