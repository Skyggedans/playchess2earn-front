import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_stats.dart';
import 'package:playchess2earn/src/features/user/data/models/rating_history_request.dart';
import 'package:playchess2earn/src/features/user/data/models/user_rating.dart';
import 'package:retrofit/retrofit.dart';

part 'ratings_api.g.dart';

@RestApi()
abstract class RatingsApi {
  factory RatingsApi(Dio dio, {String baseUrl}) = _RatingsApi;

  @GET('/user/{userId}/ratings')
  Future<List<UserRatingModel>> getRatings({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// The statistics panel. [request] is null for "across every category" —
  /// variant and speed are given together or not at all.
  @GET('/user/{userId}/stats')
  Future<ProfileStatsModel> getStats({
    @Path() required int userId,
    @Queries() RatingHistoryRequestModel? request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/{userId}/rating-history')
  Future<List<RatingHistoryPointModel>> getRatingHistory({
    @Path() required int userId,
    @Queries() required RatingHistoryRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
