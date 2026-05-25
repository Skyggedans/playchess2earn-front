import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/mappers/lobby_mapper.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModel;

class LobbyRemoteDataSource {
  LobbyRemoteDataSource(this._lobbyApi, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final LobbyApi _lobbyApi;
  final CancelToken? _cancelToken;

  Future<GameModel> acceptGame({required String id}) {
    return _lobbyApi.acceptGame(id: id, cancelToken: _cancelToken);
  }

  Future<void> cancelAllChallenges() {
    return _lobbyApi.cancelAllChallenges(cancelToken: _cancelToken);
  }

  Future<void> cancelGame({required String id}) {
    return _lobbyApi.cancelGame(id: id, cancelToken: _cancelToken);
  }

  Future<GameModel> createGame({required Game game}) {
    return _lobbyApi.createGame(
      request: CreateGameRequest.fromEntity(game),
      cancelToken: _cancelToken,
    );
  }

  Future<GameModel> getGameById({required String id}) {
    return _lobbyApi.getGameById(id: id, cancelToken: _cancelToken);
  }

  Future<LobbyResponse> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
  }) {
    return _lobbyApi.getGames(
      status: gameStatusToGameModelStatus(status ?? .waiting),
      owner: owner,
      page: pageNumber,
      size: pageSize,
      sort: sorting?.field,
      cancelToken: _cancelToken,
    );
  }
}
