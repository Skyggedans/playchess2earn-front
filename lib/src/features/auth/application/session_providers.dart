import 'package:dio/dio.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/storage/providers/storage.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/token_local_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/network/token_interceptor.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/token_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/refresh_tokens.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_out.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'session_providers.g.dart';

@riverpod
TokenRepository tokenRepository(Ref ref) {
  return TokenRepositoryImpl(
    TokenLocalDataSource(ref.read(secureStorageProvider)),
  );
}

@riverpod
class AccessTokenState extends _$AccessTokenState {
  Future<void> persistTokens(String accessToken, {String? refreshToken}) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _tokenRepo.setAccessToken(accessToken);

      if (refreshToken != null) {
        await _tokenRepo.setRefreshToken(refreshToken);
      }

      return accessToken;
    });
  }

  Future<void> clearTokens() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _tokenRepo.clearAllTokens();

      return null;
    });
  }

  Future<void> refreshTokens() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      try {
        return await ref.read(refreshTokensUseCaseProvider).call();
      } catch (error, stackTrace) {
        ref.read(talkerProvider).handle(error, stackTrace);
        return null;
      }
    });
  }

  TokenRepository get _tokenRepo => ref.read(tokenRepositoryProvider);

  @override
  FutureOr<String?> build() async {
    return await _tokenRepo.accessToken;
  }
}

@riverpod
Dio authorizedDio(Ref ref) {
  return createDio(
    ref,
    interceptors: [
      TokenInterceptor(
        readAccessToken: () => ref.read(tokenRepositoryProvider).accessToken,
        refreshAccessToken: () async {
          await ref.read(accessTokenStateProvider.notifier).refreshTokens();

          return ref.read(accessTokenStateProvider).value;
        },
        clearSession: () =>
            ref.read(accessTokenStateProvider.notifier).clearTokens(),
      ),
    ],
  );
}

@riverpod
SignInRepository signInRepository(Ref ref) {
  return SignInRepositoryImpl(
    AuthRemoteDataSource(
      AuthApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
    ),
  );
}

@riverpod
SignOutUseCase signOutUseCase(Ref ref) {
  return SignOutUseCase(tokenRepository: ref.read(tokenRepositoryProvider));
}

@riverpod
RefreshTokensUseCase refreshTokensUseCase(Ref ref) {
  return RefreshTokensUseCase(
    signInRepository: ref.read(signInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
    isTokenExpired: JwtDecoder.isExpired,
  );
}
