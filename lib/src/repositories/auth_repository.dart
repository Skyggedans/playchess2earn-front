import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepository {
  AuthRepository(this.ref);

  static const _accessTokenKey = 'accessToken';
  static const _refreshTokenKey = 'refreshToken';

  final Ref ref;

  Future<SharedPreferences> get _sharedPrefs async =>
      await ref.read(sharedPreferencesProvider.future);

  Future<String?> get accessToken async =>
      (await _sharedPrefs).getString(_accessTokenKey);

  Future<String?> get refreshToken async =>
      (await _sharedPrefs).getString(_refreshTokenKey);

  Future<void> setAccessToken(String token) async {
    (await _sharedPrefs).setString(_accessTokenKey, token);
  }

  Future<void> setRefreshToken(String token) async {
    (await _sharedPrefs).setString(_refreshTokenKey, token);
  }

  Future<void> clearAccessToken() async {
    (await _sharedPrefs).remove(_accessTokenKey);
  }

  Future<void> clearRefreshToken() async {
    (await _sharedPrefs).remove(_refreshTokenKey);
  }
}
