import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:retrofit/retrofit.dart';

part 'rest_client.g.dart';

@RestApi(
  parser: Parser.FlutterCompute,
)
abstract class RestClient {
  factory RestClient(
    Dio dio, {
    String baseUrl,
  }) = _RestClient;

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

  @POST('/logout')
  Future<void> signOut({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/{id}')
  Future<UserModel> getUserById({
    @Path('id') required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/@me')
  Future<UserModel> getCurrentUser({
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/user')
  Future<void> updateUser({
    @Body() required UpdateUserRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/user')
  Future<void> deleteUser({
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/confirm')
  Future<void> confirmEmail({
    @Query('token') required String token,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/password/reset')
  Future<void> resetPassword({
    @Query('email') required String email,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/password/change')
  Future<void> changePassword({
    @Body() required ChangePasswordRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/avatar')
  Future<AvatarModel> getAvatar({
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/avatar')
  Future<AvatarModel> uploadAvatar({
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/avatar')
  Future<void> deleteAvatar({
    @CancelRequest() CancelToken? cancelToken,
  });
}
