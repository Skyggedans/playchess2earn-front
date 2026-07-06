import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/follow.dart';
import 'package:retrofit/retrofit.dart';

part 'follows_api.g.dart';

@RestApi()
abstract class FollowsApi {
  factory FollowsApi(Dio dio, {String baseUrl}) = _FollowsApi;

  @GET('/follows/{userId}/status')
  Future<FollowStatusModel> status({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/follows/{userId}/count')
  Future<FollowCountsModel> counts({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/follows/{userId}')
  Future<void> follow({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/follows/{userId}')
  Future<void> unfollow({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
