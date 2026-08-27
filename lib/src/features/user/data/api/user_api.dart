import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/user/data/models/user.dart';
import 'package:retrofit/retrofit.dart';

part 'user_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class UserApi {
  factory UserApi(Dio dio, {String baseUrl}) = _UserApi;

  @POST('/auth/signup')
  Future<void> createUser({
    @Body() required CreateUserRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/{id}')
  Future<UserModel> getUserById({
    @Path('id') required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/{nickname}')
  Future<UserModel> getUserByNickname({
    @Path('nickname') required String nickname,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/confirm')
  Future<void> confirmEmail({
    @Query('token') required String token,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/confirm/resend')
  Future<void> resendConfirmation({
    @Query('email') required String email,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/@me')
  Future<UserModel> getCurrentUser({@CancelRequest() CancelToken? cancelToken});

  @PUT('/user/@me')
  Future<void> updateUser({
    @Body() required UpdateUserRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/user/@me')
  Future<void> deleteUser({@CancelRequest() CancelToken? cancelToken});

  @GET('/user/password/reset')
  Future<void> resetPassword({
    @Query('email') required String email,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/user/password/change')
  Future<void> changePassword({
    @Query('token') required String token,
    @Body() required ChangePasswordRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/user/@me/avatar')
  Future<UserAvatar> getAvatar({@CancelRequest() CancelToken? cancelToken});

  /// The part MUST carry a filename and a content type. Declared as raw bytes
  /// it generates `MultipartFile.fromBytes(file, filename: null)`, Dio then
  /// sends `application/octet-stream`, and the server refuses it — which is
  /// what has been wrong with the brand-logo binding all along.
  @POST('/user/@me/avatar')
  @MultiPart()
  Future<UserAvatar> uploadAvatar({
    @Part(name: 'file') required MultipartFile file,
    @CancelRequest() CancelToken? cancelToken,
  });

  @DELETE('/user/@me/avatar')
  Future<void> deleteAvatar({@CancelRequest() CancelToken? cancelToken});
}
