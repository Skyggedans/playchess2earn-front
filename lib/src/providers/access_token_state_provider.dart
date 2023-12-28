import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'access_token_state_provider.g.dart';

@riverpod
class AccessTokenState extends _$AccessTokenState {
  AuthRepository get _authRepository => ref.read(authRepositoryProvider);

  Future<void> persistTokens(AuthTokens tokens) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _authRepository.setAccessToken(tokens.accessToken);

      if (tokens.refreshToken != null) {
        await _authRepository.setRefreshToken(tokens.refreshToken!);
      }

      return tokens.accessToken;
    });
  }

  Future<void> clearTokens() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _authRepository.clearAllTokens();

      return null;
    });
  }

  @override
  FutureOr<String?> build() {
    return _authRepository.accessToken;
  }
}
