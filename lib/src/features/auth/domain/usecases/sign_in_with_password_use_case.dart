import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class SignInWithPasswordUseCase {
  const SignInWithPasswordUseCase({
    required this._signInRepository,
    required this._tokenRepository,
  });

  final SignInRepository _signInRepository;
  final TokenRepository _tokenRepository;

  /// Authenticates and persists the returned tokens. Fetching the user is left to
  /// [AuthController.build] (see [SignInWithGoogleUseCase]) — calling `getCurrent()`
  /// here races the token-state reload and 401s on `/user/@me`.
  Future<void> call(String userName, String password) async {
    try {
      final tokens = await _signInRepository.signIn(userName, password);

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
