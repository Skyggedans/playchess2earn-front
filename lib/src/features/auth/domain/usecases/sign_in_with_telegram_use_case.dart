import 'package:playchess2earn/src/features/auth/domain/repositories/telegram_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

/// Signs in inside the Telegram Mini App (EG-849), by the launch's `initData`.
class SignInWithTelegramUseCase {
  const SignInWithTelegramUseCase({
    required this._telegramSignInRepository,
    required this._tokenRepository,
  });

  final TelegramSignInRepository _telegramSignInRepository;
  final TokenRepository _tokenRepository;

  /// Redeems [initData] and persists the returned tokens. Fetching the user is
  /// left to [AuthController.build], as the wallet and Google flows leave it.
  Future<void> call(String initData) async {
    try {
      final tokens = await _telegramSignInRepository.signIn(initData);

      await _tokenRepository.setAccessToken(tokens.$1);

      if (tokens.$2 != null) {
        await _tokenRepository.setRefreshToken(tokens.$2!);
      }
    } catch (_) {
      await _tokenRepository.clearAllTokens();

      rethrow;
    }
  }
}
