import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/models/friend.dart';
import 'package:retrofit/retrofit.dart';

part 'friends_api.g.dart';

@RestApi()
abstract class FriendsApi {
  factory FriendsApi(Dio dio, {String baseUrl}) = _FriendsApi;

  @GET('/friends/{userId}')
  Future<List<FriendModel>> getFriends({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/friends/me/requests')
  Future<List<FriendRequestModel>> getRequests({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/friends/{userId}/status')
  Future<FriendStatusModel> status({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/friends/{userId}')
  Future<void> sendRequest({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/friends/{userId}/accept')
  Future<void> accept({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/friends/{userId}/decline')
  Future<void> decline({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/friends/{userId}/request')
  Future<void> cancelRequest({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/friends/{userId}')
  Future<void> remove({
    @Path() required int userId,
    @CancelRequest() CancelToken? cancelToken,
  });
}
