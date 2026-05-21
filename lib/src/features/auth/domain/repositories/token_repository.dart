abstract interface class TokenRepository {
  Future<String?> get accessToken;

  Future<String?> get refreshToken;

  Future<void> setAccessToken(String token);

  Future<void> setRefreshToken(String token);

  Future<void> clearAccessToken();

  Future<void> clearRefreshToken();

  Future<void> clearAllTokens();
}
