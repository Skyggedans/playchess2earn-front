import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';

class RefreshTokensUseCase {
  const RefreshTokensUseCase({
    required this._signInRepository,
    required this._tokenRepository,
    required this._isTokenExpired,
  });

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
    } on DioException catch (error) {
      // Only the server's refusal ends the session. Anything that never
      // reached a verdict -- no connection, a timeout, a 5xx while a replica
      // restarts -- keeps the tokens for the next try (EG-710).
      if (!_isRefusal(error)) throw SessionRefreshUnavailable(error);

      await _tokenRepository.clearAllTokens();

      rethrow;
    }
  }

  static bool _isRefusal(DioException error) =>
      const {400, 401, 403}.contains(error.response?.statusCode);
}
