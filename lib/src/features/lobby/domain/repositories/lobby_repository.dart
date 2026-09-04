import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

abstract interface class LobbyRepository {
  Future<Game> acceptGame(String id);

  Future<void> cancelAllChallenges();

  Future<void> cancelGame(String id);

  Future<Game> createGame(Game game);

  Future<Game> getGameById(String id);

  Future<List<Game>> getIncomingChallenges();

  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  });

  Future<Lobby> getMyGames({LobbyStatus? status});

  /// Adds [commission] to the waiting game [id]'s priority bid, returning the
  /// game with its recomputed `position`.
  Future<Game> setCommission(String id, double commission);
}
