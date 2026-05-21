import 'package:playchess2earn/src/features/auth/data/datasources/token_local_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class TokenRepositoryImpl implements TokenRepository {
  TokenRepositoryImpl(this._localDataSource);

  final TokenLocalDataSource _localDataSource;

  @override
  Future<String?> get accessToken => _localDataSource.readAccessToken();

  @override
  Future<String?> get refreshToken => _localDataSource.readRefreshToken();

  @override
  Future<void> setAccessToken(String token) async {
    await _localDataSource.writeAccessToken(token);
  }

  @override
  Future<void> setRefreshToken(String token) async {
    await _localDataSource.writeRefreshToken(token);
  }

  @override
  Future<void> clearAccessToken() async {
    await _localDataSource.clearAccessToken();
  }

  @override
  Future<void> clearRefreshToken() async {
    await _localDataSource.clearRefreshToken();
  }

  @override
  Future<void> clearAllTokens() async {
    await clearAccessToken();
    await clearRefreshToken();
  }
}
