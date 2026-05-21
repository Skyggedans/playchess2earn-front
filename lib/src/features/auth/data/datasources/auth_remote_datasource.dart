import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._restClient);

  final RestClient _restClient;

  Future<SignInResponse> signIn({
    required String userName,
    required String password,
  }) {
    return _restClient.signIn(
      request: SignInRequest(username: userName, password: password),
    );
  }

  Future<RefreshTokenResponse> refreshTokens({
    required String accessToken,
    required String refreshToken,
  }) {
    return _restClient.refreshToken(
      request: RefreshTokenRequest(
        accessToken: accessToken,
        refreshToken: refreshToken,
      ),
    );
  }
}
