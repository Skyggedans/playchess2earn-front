import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/utils/device_label.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/eip1193/eip1193.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/features/auth/data/datasources/eip1193/eip1193_web.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:playchess2earn/src/features/auth/data/network/auth_error_mapper.dart';

/// The only place that talks to both the browser wallet and our API.
class WalletSignInDataSource {
  WalletSignInDataSource(this._authApi);

  final AuthApi _authApi;

  Future<SignInResponse> signIn() async {
    if (!hasInjectedProvider()) throw const WalletUnavailableException();

    // Throws WalletSignatureRejectedException if the user declines the connect
    // prompt — the page treats that as a non-event.
    final address = await requestAccount();
    final deviceName = await resolveDeviceLabel();

    try {
      final challenge = await _authApi.walletNonce(
        request: WalletNonceRequest(address: address),
      );

      // Signed verbatim. The client never builds EIP-4361 text: the server
      // minted this string, stored it, and will verify against those exact
      // bytes.
      final signature = await personalSign(
        message: challenge.message,
        address: address,
      );

      return await _authApi.walletVerify(
        request: WalletVerifyRequest(
          nonce: challenge.nonce,
          signature: signature,
        ),
        deviceName: deviceName,
      );
    } on DioException catch (error) {
      throw AuthErrorMapper.map(error);
    }
  }
}
