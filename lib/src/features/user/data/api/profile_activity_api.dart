import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/profile_activity.dart';
import 'package:retrofit/retrofit.dart';

part 'profile_activity_api.g.dart';

@RestApi()
abstract class ProfileActivityApi {
  factory ProfileActivityApi(Dio dio, {String baseUrl}) = _ProfileActivityApi;

  /// One cursor page of the feed, newest first. [before] is epoch ms and
  /// exclusive; omit it for the first page.
  @GET('/user/{userId}/activity')
  Future<List<ProfileActivityModel>> getActivity({
    @Path() required int userId,
    @Query('before') int? before,
    @Query('limit') int? limit,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/{userId}/earnings')
  Future<UserEarningsModel> getEarnings({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
