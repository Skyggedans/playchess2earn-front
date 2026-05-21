import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenLocalDataSource {
  TokenLocalDataSource(this._secureStorage);

  static const _accessTokenKey = 'accessToken';
  static const _refreshTokenKey = 'refreshToken';

  final FlutterSecureStorage _secureStorage;

  Future<String?> readAccessToken() {
    return _secureStorage.read(key: _accessTokenKey);
  }

  Future<String?> readRefreshToken() {
    return _secureStorage.read(key: _refreshTokenKey);
  }

  Future<void> writeAccessToken(String token) {
    return _secureStorage.write(key: _accessTokenKey, value: token);
  }

  Future<void> writeRefreshToken(String token) {
    return _secureStorage.write(key: _refreshTokenKey, value: token);
  }

  Future<void> clearAccessToken() {
    return _secureStorage.delete(key: _accessTokenKey);
  }

  Future<void> clearRefreshToken() {
    return _secureStorage.delete(key: _refreshTokenKey);
  }
}
