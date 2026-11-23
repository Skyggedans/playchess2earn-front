import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/lobby/data/api/lobby_api.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModel, GameModelStatus;

/// [_cancelToken] is bound only to reads. Its owner,
/// `lobbyRemoteDataSourceProvider`, is deliberately decoupled from the STOMP
/// channel — it does not rebuild on a websocket reconnect — and cancels the
/// token only when the lobby's REST consumers are all gone (the user leaves the
/// lobby). Writes (create/accept/cancel) still skip the token on purpose: they
/// are intentional and must complete regardless of navigation/provider churn;
/// only GETs cancel.
class LobbyRemoteDataSource {
  LobbyRemoteDataSource(this._lobbyApi, {this._cancelToken});

  final LobbyApi _lobbyApi;
  final CancelToken? _cancelToken;

  Future<GameModel> acceptGame({required String id, bool? screenCapable}) {
    return _lobbyApi.acceptGame(id: id, screenCapable: screenCapable);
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

  Future<GameModel> setCommission({required SetCommissionRequest request}) {
    return _lobbyApi.setGameCommission(request: request);
  }

  Future<GameModel> getGameById({required String id}) {
    return _lobbyApi.getGameById(id: id, cancelToken: _cancelToken);
  }

  Future<List<GameModel>> getIncomingChallenges() {
    return _lobbyApi.getIncomingChallenges(cancelToken: _cancelToken);
  }

  Future<List<GameModel>> getOutgoingChallenges() {
    return _lobbyApi.getOutgoingChallenges(cancelToken: _cancelToken);
  }

  Future<LobbyResponse> getGames({
    GameModelStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    String? sort,
    String? variant,
    String? speed,
    int? timeMs,
    int? timeIncrementMs,
    double? bet,
    bool? recordable,
  }) {
    return _lobbyApi.getGames(
      status: status,
      owner: owner,
      page: pageNumber,
      size: pageSize,
      sort: sort,
      variant: variant,
      speed: speed,
      time: timeMs,
      timeIncrement: timeIncrementMs,
      bet: bet,
      recordable: recordable,
      cancelToken: _cancelToken,
    );
  }
}
