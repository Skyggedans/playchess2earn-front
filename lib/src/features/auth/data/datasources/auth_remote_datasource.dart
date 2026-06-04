import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:playchess2earn/src/features/auth/data/network/auth_error_mapper.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._authApi);

  final AuthApi _authApi;

  Future<SignInResponse> signIn({
    required String userName,
    required String password,
  }) async {
    try {
      return await _authApi.signIn(
        request: SignInRequest(username: userName, password: password),
      );
    } on DioException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }

  Future<RefreshTokenResponse> refreshTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      return await _authApi.refreshToken(
        request: RefreshTokenRequest(
          accessToken: accessToken,
          refreshToken: refreshToken,
        ),
      );
    } on DioException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }
}
