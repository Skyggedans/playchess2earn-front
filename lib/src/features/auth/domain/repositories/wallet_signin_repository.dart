abstract interface class WalletSignInRepository {
  /// Runs the connect → challenge → sign → verify round trip and returns the
  /// session tokens.
  Future<(String accessToken, String? refreshToken)> signIn();
}
