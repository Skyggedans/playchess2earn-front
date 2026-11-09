import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/storage/providers/storage.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/token_local_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/token_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/clear_all_tokens_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/get_access_token_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/refresh_tokens_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/set_access_token_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/set_refresh_token_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_out_use_case.dart';
import 'package:playchess2earn/src/features/shared/domain/session/session_gateway.dart';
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
      await ref.read(setAccessTokenUseCaseProvider).call(token: accessToken);

      if (refreshToken != null) {
        await ref
            .read(setRefreshTokenUseCaseProvider)
            .call(token: refreshToken);
      }

      return accessToken;
    });
  }

  Future<void> clearTokens() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(clearAllTokensUseCaseProvider).call();

      return null;
    });
  }

  /// Throws [SessionRefreshUnavailable] when the refresh never reached a
  /// verdict, with the previous token kept: the player is still signed in,
  /// only this attempt failed (EG-710).
  Future<void> refreshTokens() async {
    final previous = state;

    state = const AsyncLoading();

    try {
      state = AsyncData(await ref.read(refreshTokensUseCaseProvider).call());
    } on SessionRefreshUnavailable catch (error, stackTrace) {
      ref.read(talkerProvider).handle(error, stackTrace);
      state = previous;

      rethrow;
    } catch (error, stackTrace) {
      ref.read(talkerProvider).handle(error, stackTrace);
      state = const AsyncData(null);
    }
  }

  @override
  FutureOr<String?> build() async {
    return await ref.read(getAccessTokenUseCaseProvider).call();
  }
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
  return SignOutUseCase(
    signInRepository: ref.read(signInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
  );
}

@riverpod
SetAccessTokenUseCase setAccessTokenUseCase(Ref ref) {
  return SetAccessTokenUseCase(repository: ref.read(tokenRepositoryProvider));
}

@riverpod
SetRefreshTokenUseCase setRefreshTokenUseCase(Ref ref) {
  return SetRefreshTokenUseCase(repository: ref.read(tokenRepositoryProvider));
}

@riverpod
ClearAllTokensUseCase clearAllTokensUseCase(Ref ref) {
  return ClearAllTokensUseCase(repository: ref.read(tokenRepositoryProvider));
}

@riverpod
GetAccessTokenUseCase getAccessTokenUseCase(Ref ref) {
  return GetAccessTokenUseCase(repository: ref.read(tokenRepositoryProvider));
}

@riverpod
RefreshTokensUseCase refreshTokensUseCase(Ref ref) {
  return RefreshTokensUseCase(
    signInRepository: ref.read(signInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
    isTokenExpired: JwtDecoder.isExpired,
  );
}
