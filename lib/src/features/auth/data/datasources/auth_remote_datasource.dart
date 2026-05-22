import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';

class AuthRemoteDataSource {
  AuthRemoteDataSource(this._authApi);

  final AuthApi _authApi;

  Future<SignInResponse> signIn({
    required String userName,
    required String password,
  }) {
    return _authApi.signIn(
      request: SignInRequest(username: userName, password: password),
    );
  }

  Future<RefreshTokenResponse> refreshTokens({
    required String accessToken,
    required String refreshToken,
  }) {
    return _authApi.refreshToken(
      request: RefreshTokenRequest(
        accessToken: accessToken,
        refreshToken: refreshToken,
      ),
    );
  }
}
