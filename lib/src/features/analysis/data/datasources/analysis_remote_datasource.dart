import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/analysis/data/api/analysis_api.dart';
import 'package:playchess2earn/src/features/analysis/data/models/analysis_unlock_model.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_analysis_model.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_narrative_model.dart';

/// How long the recap request waits for its answer.
///
/// The server writes a recap with Claude on its first read (EG-794) — 22 s on
/// the stand for a 30-move game — so the client's 30 s default would turn a
/// longer game's recap into FAILED while the server is still writing it.
const Duration narrativeReceiveTimeout = Duration(seconds: 120);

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

  Future<GameNarrativeModel> getNarrative(
    String gameId,
    int round,
    String lang,
  ) {
    return _api.getNarrative(
      gameId: gameId,
      round: round,
      lang: lang,
      cancelToken: _cancelToken,
      options: Options(receiveTimeout: narrativeReceiveTimeout),
    );
  }

  Future<AnalysisUnlockModel> getUnlock(String gameId, int round) {
    return _api.getUnlock(
      gameId: gameId,
      round: round,
      cancelToken: _cancelToken,
    );
  }

  Future<AnalysisUnlockModel> unlock(String gameId, int round) {
    return _api.unlock(
      gameId: gameId,
      body: AnalysisUnlockRequestModel(round: round),
      cancelToken: _cancelToken,
    );
  }
}
