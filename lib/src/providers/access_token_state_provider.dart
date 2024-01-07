import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'access_token_state_provider.g.dart';

@riverpod
TokenRepository tokenRepository(TokenRepositoryRef ref) {
  return TokenRepository(ref);
}

@riverpod
class AccessTokenState extends _$AccessTokenState {
  TokenRepository get _tokenRepository => ref.read(tokenRepositoryProvider);

  Future<void> persistTokens(
    String accessToken, {
    String? refreshToken,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _tokenRepository.setAccessToken(accessToken);

      if (refreshToken != null) {
        await _tokenRepository.setRefreshToken(refreshToken);
      }

      return accessToken;
    });
  }

  Future<void> clearTokens() async {
    final accessToken = await _tokenRepository.accessToken;
    final refreshToken = await _tokenRepository.refreshToken;

    if (accessToken == null || refreshToken == null) {
      return;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _tokenRepository.clearAllTokens();

      return null;
    });
  }

  @override
  FutureOr<String?> build() async {
    return await _tokenRepository.accessToken;
  }
}
