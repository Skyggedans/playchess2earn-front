import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/wallet_signin_repository.dart';

class SignInWithWalletUseCase {
  const SignInWithWalletUseCase({
    required this._walletSignInRepository,
    required this._tokenRepository,
  });

  final WalletSignInRepository _walletSignInRepository;
  final TokenRepository _tokenRepository;

  /// Proves an address and persists the returned tokens. Fetching the user is
  /// left to [AuthController.build] for the same reason the Google flow leaves
  /// it: calling `getCurrent()` here races the token reload and hits
  /// `/user/@me` before the interceptor can attach the token.
  Future<void> call() async {
    try {
      final tokens = await _walletSignInRepository.signIn();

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
