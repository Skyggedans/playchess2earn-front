import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/matchmaking.dart';
import 'package:retrofit/retrofit.dart';

part 'matchmaking_api.g.dart';

/// Every call answers with the caller's whole [MatchmakingStateModel] rather
/// than a fragment, so the screen renders one object and can never assemble a
/// state the server did not send.
@RestApi(parser: .FlutterCompute)
abstract class MatchmakingApi {
  factory MatchmakingApi(Dio dio, {String baseUrl}) = _MatchmakingApi;

  /// Where the caller stands — how a reloaded page rejoins its own search.
  @GET('/matchmaking')
  Future<MatchmakingStateModel> current({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/matchmaking')
  Future<MatchmakingStateModel> startSearch({
    @Body() required MatchmakingSearchRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/matchmaking')
  Future<MatchmakingStateModel> cancelSearch({
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/matchmaking/{pairingId}/accept')
  Future<MatchmakingStateModel> accept({
    @Path() required String pairingId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/matchmaking/{pairingId}/decline')
  Future<MatchmakingStateModel> decline({
    @Path() required String pairingId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Liquidity of one pool, readable without holding a seek.
  @POST('/matchmaking/pool')
  Future<MatchmakingPoolStatsModel> poolStats({
    @Body() required MatchmakingSearchRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
