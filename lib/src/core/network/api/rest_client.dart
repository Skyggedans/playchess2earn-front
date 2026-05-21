import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/user/data/models/user.dart';
import 'package:retrofit/retrofit.dart';

part 'rest_client.g.dart';

@RestApi(parser: Parser.FlutterCompute)
abstract class RestClient {
  factory RestClient(Dio dio, {String baseUrl}) = _RestClient;

  @POST('/auth/signup')
  Future<void> createUser({
    @Body() required CreateUserRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/auth/login')
  Future<SignInResponse> signIn({
    @Body() required SignInRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/auth/token')
  Future<RefreshTokenResponse> refreshToken({
    @Body() required RefreshTokenRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/{id}')
  Future<UserModel> getUserById({
    @Path('id') required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/confirm')
  Future<UserModel> confirmEmail({
    @Query('token') required String token,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/@me')
  Future<UserModel> getCurrentUser({@CancelRequest() CancelToken? cancelToken});

  @PUT('/user')
  Future<void> updateUser({
    @Body() required UpdateUserRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/user')
  Future<void> deleteUser({@CancelRequest() CancelToken? cancelToken});

  @GET('/user/password/reset')
  Future<void> resetPassword({
    @Query('email') required String email,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/password/change')
  Future<void> changePassword({
    @Body() required ChangePasswordRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/avatar')
  Future<UserAvatar> getAvatar({@CancelRequest() CancelToken? cancelToken});

  @POST('/user/avatar')
  Future<UserAvatar> uploadAvatar({@CancelRequest() CancelToken? cancelToken});

  @DELETE('/user/avatar')
  Future<void> deleteAvatar({@CancelRequest() CancelToken? cancelToken});

  @GET('/lobby')
  Future<LobbyResponse> getGames({
    @Query('status') GameModelStatus? status,
    @Query('owner') String? owner,
    @Query('page') int? page,
    @Query('size') int? size,
    @Query('sort') String? sort,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/lobby/{id}')
  Future<GameModel> getGameById({
    @Path('id') required String id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/lobby')
  Future<GameModel> createGame({
    @Body() required CreateGameRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/lobby/{id}')
  Future<void> cancelGame({
    @Path() required String id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/lobby/{id}/accept')
  Future<GameModel> acceptGame({
    @Path() required String id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/lobby/challenge')
  Future<void> cancelAllChallenges({@CancelRequest() CancelToken? cancelToken});

  @PUT('/lobby/commission')
  Future<GameModel> setGameCommission({
    @Body() required SetCommissionRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/notification/{id}/accept')
  Future<void> acceptNotification({
    @Path() required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/notification/{id}/decline')
  Future<void> declineNotification({
    @Path() required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/notification/{id}')
  Future<void> deleteNotification({
    @Path() required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/notification')
  Future<void> clearAllNotifications({
    @CancelRequest() CancelToken? cancelToken,
  });
}
