import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/utils/device_label.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:playchess2earn/src/features/auth/data/network/auth_error_mapper.dart';

/// Redeems the Telegram Mini App's launch data for a session (EG-849).
class TelegramSignInDataSource {
  TelegramSignInDataSource(this._authApi);

  final AuthApi _authApi;

  Future<SignInResponse> signIn(String initData) async {
    final deviceName = await resolveDeviceLabel();

    try {
      return await _authApi.telegramSignIn(
        request: TelegramSignInRequest(initData: initData),
        deviceName: deviceName,
      );
    } on DioException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }
}
