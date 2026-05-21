import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:playchess2earn/src/core/storage/providers/storage.dart';

class TokenRepository {
  TokenRepository(this.ref);

  static const _accessTokenKey = 'accessToken';
  static const _refreshTokenKey = 'refreshToken';

  final Ref ref;

  FlutterSecureStorage get _secureStorage => ref.read(secureStorageProvider);

  Future<String?> get accessToken async =>
      await _secureStorage.read(key: _accessTokenKey);

  Future<String?> get refreshToken async =>
      await _secureStorage.read(key: _refreshTokenKey);

  Future<void> setAccessToken(String token) async {
    await _secureStorage.write(key: _accessTokenKey, value: token);
  }

  Future<void> setRefreshToken(String token) async {
    await _secureStorage.write(key: _refreshTokenKey, value: token);
  }

  Future<void> clearAccessToken() async {
    await _secureStorage.delete(key: _accessTokenKey);
  }

  Future<void> clearRefreshToken() async {
    await _secureStorage.delete(key: _refreshTokenKey);
  }

  Future<void> clearAllTokens() async {
    await clearAccessToken();
    await clearRefreshToken();
  }
}
