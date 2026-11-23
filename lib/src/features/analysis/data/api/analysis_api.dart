import 'package:dio/dio.dart';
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
}
