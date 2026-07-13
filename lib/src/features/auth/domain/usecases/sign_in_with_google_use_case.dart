import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase({
    required this._googleSignInRepository,
    required this._tokenRepository,
  });

  final GoogleSignInRepository _googleSignInRepository;
  final TokenRepository _tokenRepository;

  /// Runs the OAuth flow and persists the returned tokens. Fetching the user is
  /// deliberately left to [AuthController.build], which re-runs once the reloaded
  /// token state exposes the fresh access token to the authorized client. Calling
  /// `getCurrent()` here instead races that reload and hits `/user/@me` before the
  /// interceptor can attach the token — a spurious 401.
  Future<void> call() async {
    try {
      final tokens = await _googleSignInRepository.signIn();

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
