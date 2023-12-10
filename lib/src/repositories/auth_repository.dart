import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthRepository {
  AuthRepository(this.ref);

  static const _accessTokenKey = 'accessToken';
  static const _refreshTokenKey = 'refreshToken';

  final Ref ref;

  Future<SharedPreferences> get sharedPrefs async =>
      await ref.read(sharedPreferencesProvider.future);

  Future<String?> getAccessToken() async {
    return (await sharedPrefs).getString(_accessTokenKey);
  }

  Future<String?> getRefreshToken() async {
    return (await sharedPrefs).getString(_refreshTokenKey);
  }

  Future<void> setAccessToken(String token) async {
    (await sharedPrefs).setString(_accessTokenKey, token);
  }

  Future<void> setRefreshToken(String token) async {
    (await sharedPrefs).setString(_refreshTokenKey, token);
  }

  Future<void> clearAccessToken() async {
    (await sharedPrefs).remove(_accessTokenKey);
  }

  Future<void> clearRefreshToken() async {
    (await sharedPrefs).remove(_refreshTokenKey);
  }
}
