import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/user_performance.dart';
import 'package:retrofit/retrofit.dart';

part 'performance_api.g.dart';

@RestApi()
abstract class PerformanceApi {
  factory PerformanceApi(Dio dio, {String baseUrl}) = _PerformanceApi;

  /// Unlike its neighbours on `/user/{userId}` this one is authenticated: it
  /// aggregates the same per-game money figures `/game/history` gates.
  @GET('/user/{userId}/performance')
  Future<UserPerformanceModel> getPerformance({
    @Path() required int userId,
    @Query('period') required String period,
    @CancelRequest() CancelToken? cancelToken,
  });
}
