abstract interface class GoogleSignInRepository {
  Future<(String accessToken, String? refreshToken)> signIn();
}
