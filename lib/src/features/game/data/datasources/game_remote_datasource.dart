import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/data/api/game_api.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

class GameRemoteDataSource {
  GameRemoteDataSource(this._api, {this._cancelToken});

  final GameApi _api;
  final CancelToken? _cancelToken;

  Future<GameModel> getById(String id) {
    return _api.getById(id: id, cancelToken: _cancelToken);
  }

  Future<void> claimForfeit(String id) {
    return _api.claimForfeit(id: id, cancelToken: _cancelToken);
  }
}
