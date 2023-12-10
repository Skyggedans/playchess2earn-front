import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:retrofit/retrofit.dart';

part 'rest_client.g.dart';

@RestApi(
  baseUrl: String.fromEnvironment('baseUrl'),
  parser: Parser.FlutterCompute,
)
abstract class RestClient {
  factory RestClient(Dio dio, {String baseUrl}) = _RestClient;

  @GET('/user/{id}')
  Future<UserModel> getUserById({
    @Path('id') required int id,
    @DioOptions() Options? options,
  });

  @GET('/user')
  Future<UserModel> getCurrentUser({
    @DioOptions() Options? options,
  });

  @POST('/user')
  Future<void> createUser({
    @Body() required CreateUserModel user,
    @DioOptions() Options? options,
  });

  @PUT('/user')
  Future<void> updateUser({
    @Body() required UpdateUserModel user,
    @DioOptions() Options? options,
  });

  @DELETE('/user')
  Future<void> deleteUser({
    @DioOptions() Options? options,
  });

  @DELETE('/confirm')
  Future<void> confirmEmail({
    @Query('token') required String token,
    @DioOptions() Options? options,
  });

  @GET('/password/reset')
  Future<void> resetPassword({
    @Query('email') required String email,
    @DioOptions() Options? options,
  });

  @POST('/password/change')
  Future<void> changePassword({
    @Body() required ChangePasswordModel passwordChange,
    @DioOptions() Options? options,
  });

  @GET('/avatar')
  Future<AvatarModel> getAvatar({
    @DioOptions() Options? options,
  });

  @POST('/avatar')
  Future<AvatarModel> uploadAvatar({
    @DioOptions() Options? options,
  });

  @DELETE('/avatar')
  Future<void> deleteAvatar({
    @DioOptions() Options? options,
  });
}
