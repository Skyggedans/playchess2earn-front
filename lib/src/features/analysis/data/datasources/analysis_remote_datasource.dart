import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/analysis/data/api/analysis_api.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_analysis_model.dart';

class AnalysisRemoteDataSource {
  AnalysisRemoteDataSource(this._api, {this._cancelToken});

  final AnalysisApi _api;
  final CancelToken? _cancelToken;

  Future<GameAnalysisModel> getAnalysis(String gameId, int round) {
    return _api.getAnalysis(
      gameId: gameId,
      round: round,
      cancelToken: _cancelToken,
    );
  }
}
