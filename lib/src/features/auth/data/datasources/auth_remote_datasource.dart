import 'dart:async';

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

  /// Tells the server to end the session the tokens belong to (EG-538).
  ///
  /// Gives up after [_signOutTimeout] by cancelling the request: a sign-out
  /// waits for nobody, and a cancel, unlike a timeout, is no client error.
  Future<void> signOut({String? accessToken, String? refreshToken}) async {
    final cancelToken = CancelToken();
    final timer = Timer(_signOutTimeout, cancelToken.cancel);

    try {
      await _authApi.signOut(
        request: SignOutRequest(
          accessToken: accessToken,
          refreshToken: refreshToken,
        ),
        cancelToken: cancelToken,
      );
    } on DioException catch (error) {
      throw AuthErrorMapper.map(error);
    } finally {
      timer.cancel();
    }
  }
}
