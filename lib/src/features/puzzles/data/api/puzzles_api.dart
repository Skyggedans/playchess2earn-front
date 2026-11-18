import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:retrofit/retrofit.dart';

part 'puzzles_api.g.dart';

@RestApi()
abstract class PuzzlesApi {
  factory PuzzlesApi(Dio dio, {String baseUrl}) = _PuzzlesApi;

  @GET('/puzzles/modes')
  Future<List<PuzzleModeInfoModel>> getModes({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/puzzles/demo')
  Future<PuzzleDemoModel> getDemo({@CancelRequest() CancelToken? cancelToken});

  @GET('/puzzles/leaderboard')
  Future<PuzzleLeaderboardModel> getLeaderboard({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/puzzles/hub')
  Future<PuzzleHubModel> getHub({@CancelRequest() CancelToken? cancelToken});

  @GET('/puzzles/stats/@me')
  Future<PuzzleStatsModel> getStats({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/puzzles/free')
  Future<PuzzleSessionModel> startFree({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/puzzles/sessions')
  Future<PuzzleSessionModel> startSession(
    @Body() PuzzleSessionCreateModel body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/puzzles/sessions/{sessionId}/cashout')
  Future<PuzzleSessionModel> cashOut(
    @Path('sessionId') String sessionId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/puzzles/sessions/{sessionId}/finish')
  Future<PuzzleSessionModel> finish(
    @Path('sessionId') String sessionId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/puzzles/sessions/{sessionId}')
  Future<PuzzleSessionModel> getSession(
    @Path('sessionId') String sessionId, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/puzzles/sessions/{sessionId}/move')
  Future<PuzzleMoveResultModel> submitMove(
    @Path('sessionId') String sessionId,
    @Body() PuzzleMoveRequestModel body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/puzzles/sessions/{sessionId}/hint')
  Future<PuzzleHintResultModel> requestHint(
    @Path('sessionId') String sessionId,
    @Body() PuzzleHintRequestModel body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/puzzles/sessions/{sessionId}')
  Future<PuzzleSessionModel> leave(
    @Path('sessionId') String sessionId, {
    @CancelRequest() CancelToken? cancelToken,
  });
}
