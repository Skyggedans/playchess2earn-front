abstract interface class TelegramSignInRepository {
  /// Redeems the Telegram Mini App's signed launch data for the session tokens.
  Future<(String accessToken, String? refreshToken)> signIn(String initData);
}
