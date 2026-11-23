import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/analysis/data/models/analysis_unlock_model.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_analysis_model.dart';
import 'package:playchess2earn/src/features/analysis/data/models/game_narrative_model.dart';
import 'package:retrofit/retrofit.dart';

part 'analysis_api.g.dart';

@RestApi()
abstract class AnalysisApi {
  factory AnalysisApi(Dio dio, {String baseUrl}) = _AnalysisApi;

  @GET('/game/{gameId}/analysis')
  Future<GameAnalysisModel> getAnalysis({
    @Path() required String gameId,
    @Query('round') int? round,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/game/{gameId}/narrative')
  Future<GameNarrativeModel> getNarrative({
    @Path() required String gameId,
    @Query('round') int? round,
    @Query('lang') String? lang,
    @CancelRequest() CancelToken? cancelToken,
    @DioOptions() Options? options,
  });

  /// Whether the caller has unlocked the round's AI analysis (EG-807).
  @GET('/game/{gameId}/analysis/unlock')
  Future<AnalysisUnlockModel> getUnlock({
    @Path() required String gameId,
    @Query('round') int? round,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Spends a credit on the round when it needs one: to unlock it, or for ten
  /// more questions once its own are used.
  @POST('/game/{gameId}/analysis/unlock')
  Future<AnalysisUnlockModel> unlock({
    @Path() required String gameId,
    @Body() required AnalysisUnlockRequestModel body,
    @CancelRequest() CancelToken? cancelToken,
  });
}
