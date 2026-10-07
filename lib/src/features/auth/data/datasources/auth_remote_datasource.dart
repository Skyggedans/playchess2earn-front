import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/utils/device_label.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:playchess2earn/src/features/auth/data/network/auth_error_mapper.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(
    this._authApi, {
    this._signOutTimeout = const Duration(seconds: 3),
  });

  final AuthApi _authApi;
  final Duration _signOutTimeout;

  Future<SignInResponse> signIn({
    required String userName,
    required String password,
  }) async {
    final deviceName = await resolveDeviceLabel();

    try {
      return await _authApi.signIn(
        request: SignInRequest(username: userName, password: password),
        deviceName: deviceName,
      );
    } on DioException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }

  Future<RefreshTokenResponse> refreshTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    // Sent so a pre-sessions token (no session id) refreshed into a real session
    // gets a device label rather than showing as an unknown device.
    final deviceName = await resolveDeviceLabel();

    try {
      return await _authApi.refreshToken(
        request: RefreshTokenRequest(
          accessToken: accessToken,
          refreshToken: refreshToken,
        ),
        deviceName: deviceName,
      );
    } on DioException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }

  Future<void> signOut({String? accessToken, String? refreshToken}) async {}
}
