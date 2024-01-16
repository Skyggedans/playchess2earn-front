import 'package:dio/dio.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'access_token_state_provider.g.dart';

@riverpod
TokenRepository tokenRepository(TokenRepositoryRef ref) => TokenRepository(ref);

@riverpod
class AccessTokenState extends _$AccessTokenState {
  Future<void> persistTokens(
    String accessToken, {
    String? refreshToken,
  }) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () async {
        await _tokenRepo.setAccessToken(accessToken);

        if (refreshToken != null) {
          await _tokenRepo.setRefreshToken(refreshToken);
        }

        return accessToken;
      },
    );
  }

  Future<void> clearTokens() async {
    final accessToken = await _tokenRepo.accessToken;
    final refreshToken = await _tokenRepo.refreshToken;

    if (accessToken == null || refreshToken == null) {
      return;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () async {
        await _tokenRepo.clearAllTokens();

        return null;
      },
    );
  }

  Future<void> refreshTokens() async {
    state = const AsyncValue.data(null);

    state = await AsyncValue.guard(
      () async {
        final accessToken = await _tokenRepo.accessToken;
        final refreshToken = await _tokenRepo.refreshToken;

        if (accessToken != null &&
            refreshToken != null &&
            !JwtDecoder.isExpired(refreshToken)) {
          try {
            final response = await _restClient.refreshToken(
              request: RefreshTokenRequest(
                accessToken: accessToken,
                refreshToken: refreshToken,
              ),
            );

            await _tokenRepo.setAccessToken(response.accessToken);
            await _tokenRepo.setRefreshToken(response.refreshToken);

            return response.accessToken;
          } on DioException catch (error, stackTrace) {
            ref.read(talkerProvider).handle(error, stackTrace);
            await _tokenRepo.clearAllTokens();

            return null;
          }
        } else {
          await _tokenRepo.clearAllTokens();

          return null;
        }
      },
    );
  }

  TokenRepository get _tokenRepo => ref.read(tokenRepositoryProvider);

  RestClient get _restClient => ref.read(restClientProvider());

  @override
  FutureOr<String?> build() async {
    return await _tokenRepo.accessToken;
  }
}
