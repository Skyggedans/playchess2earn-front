import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_status.dart';

abstract interface class LobbyRepository {
  Future<Game> acceptGame(String id);

  Future<void> cancelAllChallenges();

  Future<void> cancelGame(String id);

  Future<Game> createGame(Game game);

  Future<Game> getGameById(String id);

  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
  });

  Future<Lobby> getMyGames({LobbyStatus? status});

  Stream<Game> watchFilteredUpdates(String topic);

  Stream<Game> watchUpdates();

  Stream<IList<GameState>> watchRunningGames(int userId);
}
