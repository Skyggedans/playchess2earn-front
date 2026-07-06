import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModel, GameModelStatus;

/// [_cancelToken] is bound only to reads. The lobby repository disposes its
/// token when the provider is torn down, and the provider rebuilds whenever the
/// shared STOMP channel it watches re-settles (e.g. after a game page churns the
/// websocket). Binding a write to that token means a mid-flight create/accept/
/// cancel gets aborted by an unrelated reconnect. Writes are intentional and
/// must complete regardless of navigation/provider churn; only GETs cancel.
class LobbyRemoteDataSource {
  LobbyRemoteDataSource(this._lobbyApi, {this._cancelToken});

  final LobbyApi _lobbyApi;
  final CancelToken? _cancelToken;

  Future<GameModel> acceptGame({required String id}) {
    return _lobbyApi.acceptGame(id: id);
  }

  Future<void> cancelAllChallenges() {
    return _lobbyApi.cancelAllChallenges();
  }

  Future<void> cancelGame({required String id}) {
    return _lobbyApi.cancelGame(id: id);
  }

  Future<GameModel> createGame({required CreateGameRequest request}) {
    return _lobbyApi.createGame(request: request);
  }

  Future<GameModel> getGameById({required String id}) {
    return _lobbyApi.getGameById(id: id, cancelToken: _cancelToken);
  }

  Future<List<GameModel>> getIncomingChallenges() {
    return _lobbyApi.getIncomingChallenges(cancelToken: _cancelToken);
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
