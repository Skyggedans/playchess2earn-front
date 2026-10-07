abstract interface class SignInRepository {
  Future<(String accessToken, String? refreshToken)> signIn(
    String userName,
    String password,
  );

  Future<(String accessToken, String? refreshToken)> refreshTokens({
    required String accessToken,
    required String refreshToken,
  });

  /// Asks the server to end the session these tokens belong to (EG-538).
  Future<void> signOut({String? accessToken, String? refreshToken});
}
