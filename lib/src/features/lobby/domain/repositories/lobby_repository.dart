import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

/// [screenCapable] on [acceptGame] and [createGame] is the seat's declaration
/// for a recorded game — whether this browser can share a whole screen. It is
/// passed only for a recorded game; null declares nothing.
abstract interface class LobbyRepository {
  Future<Game> acceptGame(String id, {bool? screenCapable});

  Future<void> cancelAllChallenges();

  Future<void> cancelGame(String id);

  Future<Game> createGame(Game game, {bool? screenCapable});

  Future<Game> getGameById(String id);

  Future<List<Game>> getIncomingChallenges();

  /// The signed-in user's own challenges still waiting for an answer, newest
  /// first.
  Future<List<Game>> getOutgoingChallenges();

  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  });

  /// Adds [commission] to the waiting game [id]'s priority bid, returning the
  /// game with its recomputed `position`.
  Future<Game> setCommission(String id, double commission);
}
