import 'package:playchess2earn/src/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';

class SignInRepositoryImpl implements SignInRepository {
  SignInRepositoryImpl(this._remoteDataSource);

  final AuthRemoteDataSource _remoteDataSource;

  @override
  Future<(String accessToken, String? refreshToken)> signIn(
    String userName,
    String password,
  ) async {
    final response = await _remoteDataSource.signIn(
      userName: userName,
      password: password,
    );

    return (response.accessToken, response.refreshToken);
  }

  @override
  Future<(String accessToken, String? refreshToken)> refreshTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final response = await _remoteDataSource.refreshTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );

    return (response.accessToken, response.refreshToken);
  }

  @override
  Future<void> signOut({String? accessToken, String? refreshToken}) =>
      _remoteDataSource.signOut(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
}
