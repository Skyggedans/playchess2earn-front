import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/game/data/api/spectators_api.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';

class SpectatorsRemoteDataSource {
  SpectatorsRemoteDataSource(this._api, {this._cancelToken});

  final SpectatorsApi _api;
  final CancelToken? _cancelToken;

  Future<GameAudienceModel> getSnapshot(String gameId) =>
      _api.getSpectators(gameId: gameId, cancelToken: _cancelToken);
}
