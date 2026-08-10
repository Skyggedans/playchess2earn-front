import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/matchmaking/data/api/matchmaking_api.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/matchmaking.dart';

/// [_cancelToken] is bound only to reads. Starting, cancelling, accepting and
/// declining a search are intentional acts that must complete regardless of
/// navigation or provider churn — a cancelled accept would leave the stake
/// escrowed with nobody watching the offer.
class MatchmakingRemoteDataSource {
  MatchmakingRemoteDataSource(this._api, {this._cancelToken});

  final MatchmakingApi _api;
  final CancelToken? _cancelToken;

  Future<MatchmakingStateModel> current() {
    return _api.current(cancelToken: _cancelToken);
  }

  Future<MatchmakingStateModel> startSearch(MatchmakingSearchRequest request) {
    return _api.startSearch(request: request);
  }

  Future<MatchmakingStateModel> cancelSearch() {
    return _api.cancelSearch();
  }

  Future<MatchmakingStateModel> accept(String pairingId) {
    return _api.accept(pairingId: pairingId);
  }

  Future<MatchmakingStateModel> decline(String pairingId) {
    return _api.decline(pairingId: pairingId);
  }

  Future<MatchmakingPoolStatsModel> poolStats(
    MatchmakingSearchRequest request,
  ) {
    return _api.poolStats(request: request, cancelToken: _cancelToken);
  }
}
