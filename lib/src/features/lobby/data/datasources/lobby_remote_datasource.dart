import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModel, GameModelStatus;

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

  Future<GameModel> createGame({required CreateGameRequest request}) {
    return _lobbyApi.createGame(request: request, cancelToken: _cancelToken);
  }

  Future<GameModel> getGameById({required String id}) {
    return _lobbyApi.getGameById(id: id, cancelToken: _cancelToken);
  }

  Future<LobbyResponse> getGames({
    GameModelStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    String? sort,
  }) {
    return _lobbyApi.getGames(
      status: status,
      owner: owner,
      page: pageNumber,
      size: pageSize,
      sort: sort,
      cancelToken: _cancelToken,
    );
  }
}
