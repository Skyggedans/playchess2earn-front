import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_status.dart';

class LobbyRemoteDataSource {
  LobbyRemoteDataSource(this._restClient, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final RestClient _restClient;
  final CancelToken? _cancelToken;

  Future<GameModel> acceptGame({required String id}) {
    return _restClient.acceptGame(id: id, cancelToken: _cancelToken);
  }

  Future<void> cancelAllChallenges() {
    return _restClient.cancelAllChallenges(cancelToken: _cancelToken);
  }

  Future<void> cancelGame({required String id}) {
    return _restClient.cancelGame(id: id, cancelToken: _cancelToken);
  }

  Future<GameModel> createGame({required Game game}) {
    return _restClient.createGame(
      request: CreateGameRequest.fromEntity(game),
      cancelToken: _cancelToken,
    );
  }

  Future<GameModel> getGameById({required String id}) {
    return _restClient.getGameById(id: id, cancelToken: _cancelToken);
  }

  Future<LobbyResponse> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
  }) {
    return _restClient.getGames(
      status: gameStatusToGameModelStatus(status ?? LobbyStatus.waiting),
      owner: owner,
      page: pageNumber,
      size: pageSize,
      sort: sorting?.field,
      cancelToken: _cancelToken,
    );
  }
}
