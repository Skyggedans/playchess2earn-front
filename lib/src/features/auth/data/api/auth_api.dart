import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:retrofit/retrofit.dart';

part 'auth_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class AuthApi {
  factory AuthApi(Dio dio, {String baseUrl}) = _AuthApi;

  @POST('/auth/login')
  Future<SignInResponse> signIn({
    @Body() required SignInRequest request,
    @Header('X-Device-Name') String? deviceName,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/auth/token')
  Future<RefreshTokenResponse> refreshToken({
    @Body() required RefreshTokenRequest request,
    @Header('X-Device-Name') String? deviceName,
    @CancelRequest() CancelToken? cancelToken,
  });
}
