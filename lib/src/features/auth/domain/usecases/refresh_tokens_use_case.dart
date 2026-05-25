import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';

class RefreshTokensUseCase {
  const RefreshTokensUseCase({
    required SignInRepository signInRepository,
    required TokenRepository tokenRepository,
    required bool Function(String token) isTokenExpired,
  }) : _signInRepository = signInRepository,
       _tokenRepository = tokenRepository,
       _isTokenExpired = isTokenExpired;

  final SignInRepository _signInRepository;
  final TokenRepository _tokenRepository;
  final bool Function(String token) _isTokenExpired;

  Future<String?> call() async {
    final accessToken = await _tokenRepository.accessToken;
    final refreshToken = await _tokenRepository.refreshToken;

    if (accessToken == null ||
        refreshToken == null ||
        _isTokenExpired(refreshToken)) {
      await _tokenRepository.clearAllTokens();

      return null;
    }

    try {
      final tokens = await _signInRepository.refreshTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      await _tokenRepository.setAccessToken(tokens.$1);

      if (tokens.$2 != null) {
        await _tokenRepository.setRefreshToken(tokens.$2!);
      }

      return tokens.$1;
    } catch (_) {
      await _tokenRepository.clearAllTokens();

      rethrow;
    }
  }
}
