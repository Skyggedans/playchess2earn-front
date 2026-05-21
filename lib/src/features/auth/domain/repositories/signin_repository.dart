abstract interface class SignInRepository {
  Future<(String accessToken, String? refreshToken)> signIn(
    String userName,
    String password,
  );

  Future<(String accessToken, String? refreshToken)> refreshTokens({
    required String accessToken,
    required String refreshToken,
  });

  Future<void> signOut();
}
