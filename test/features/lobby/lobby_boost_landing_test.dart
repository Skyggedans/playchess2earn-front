import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart' as domain;
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

Game _game(int index) => Game.defaults().copyWith(
  id: 'g$index',
  creatorNickname: 'player$index',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  position: index + 1,
);

/// Records the page each board read asked for, so the landing page after a
/// boost can be stated rather than inferred.
class _RecordingRepository implements LobbyRepository {
  final pagesRequested = <int?>[];

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async {
    // Only the board's read carries a filter; the strip and top-of-list reads
    // ask the whole waiting list and always want page zero.
    if (filter != null) {
      pagesRequested.add(pageNumber);
    }

    return Lobby(
      filteredTopic: '/topic/lobby/filter/test',
      page: domain.Page<Game, LobbySorting>(
        content: List.generate(3, _game).lock,
        number: pageNumber ?? 0,
        totalPages: 3,
        totalElements: 45,
      ),
    );
  }

  @override
  Future<Game> setCommission(String id, double commission) async =>
      _game(0);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  test('a boost lands on the page the game moved to, not the one you left', () {
    final repository = _RecordingRepository();

    final container = ProviderContainer(
      overrides: [lobbyRepositoryProvider.overrideWith((ref) => repository)],
    );

    addTearDown(container.dispose);

    return Future(() async {
      await container.read(lobbyControllerProvider.future);

      await container.read(lobbyControllerProvider.notifier).goToPage(2);

      expect(repository.pagesRequested.last, 2);

      await container.read(lobbyControllerProvider.notifier).boost('g0', 10);

      // Every tier aims at the top three and the query orders by commission
      // descending, so a boosted game is on page zero of whatever filter still
      // holds it. Refetching the page you were on reloaded page two and dropped
      // the row you had just paid to move.
      expect(repository.pagesRequested.last, 0);
    });
  });
}
