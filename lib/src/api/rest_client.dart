import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:retrofit/retrofit.dart';

part 'rest_client.g.dart';

@RestApi(
  baseUrl: AppConfig.baseurl,
  parser: Parser.FlutterCompute,
)
abstract class RestClient {
  factory RestClient(Dio dio, {String baseUrl}) = _RestClient;

  @GET('/user/{id}')
  Future<UserModel> getUserById({
    @Path('id') required int id,
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user')
  Future<UserModel> getCurrentUser({
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user')
  Future<void> createUser({
    @Body() required CreateUserModel user,
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/user')
  Future<void> updateUser({
    @Body() required UpdateUserModel user,
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/user')
  Future<void> deleteUser({
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/confirm')
  Future<void> confirmEmail({
    @Query('token') required String token,
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/password/reset')
  Future<void> resetPassword({
    @Query('email') required String email,
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/password/change')
  Future<void> changePassword({
    @Body() required ChangePasswordModel passwordChange,
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/avatar')
  Future<AvatarModel> getAvatar({
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/avatar')
  Future<AvatarModel> uploadAvatar({
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/avatar')
  Future<void> deleteAvatar({
    @DioOptions() Options? options,
    @CancelRequest() CancelToken? cancelToken,
  });
}
