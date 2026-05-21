import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/token_local_datasource.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/storage/providers/storage.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/user/presentation/controllers/user.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/google_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/token_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/services/auth_provider_service.dart';
import 'package:playchess2earn/src/features/auth/data/services/google_signin_service.dart';
import 'package:playchess2earn/src/features/auth/data/services/password_signin_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth.g.dart';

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
    final accessToken = await _tokenRepo.accessToken;
    final refreshToken = await _tokenRepo.refreshToken;

    if (accessToken == null || refreshToken == null) {
      return;
    }

    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await _tokenRepo.clearAllTokens();

      return null;
    });
  }

  Future<void> refreshTokens() async {
    state = const AsyncValue.data(null);

    state = await AsyncValue.guard(() async {
      final accessToken = await _tokenRepo.accessToken;
      final refreshToken = await _tokenRepo.refreshToken;

      if (accessToken != null &&
          refreshToken != null &&
          !JwtDecoder.isExpired(refreshToken)) {
        try {
          final tokens = await _signInRepo.refreshTokens(
            accessToken: accessToken,
            refreshToken: refreshToken,
          );

          await _tokenRepo.setAccessToken(tokens.$1);

          if (tokens.$2 != null) {
            await _tokenRepo.setRefreshToken(tokens.$2!);
          }

          return tokens.$1;
        } catch (error, stackTrace) {
          ref.read(talkerProvider).handle(error, stackTrace);
          await _tokenRepo.clearAllTokens();

          return null;
        }
      } else {
        await _tokenRepo.clearAllTokens();

        return null;
      }
    });
  }

  TokenRepository get _tokenRepo => ref.read(tokenRepositoryProvider);

  SignInRepository get _signInRepo => ref.read(signInRepositoryProvider);

  @override
  FutureOr<String?> build() async {
    return await _tokenRepo.accessToken;
  }
}

@riverpod
SignInRepository signInRepository(Ref ref) {
  return SignInRepositoryImpl(
    AuthRemoteDataSource(ref.read(restClientProvider())),
  );
}

@riverpod
PasswordSignInService passwordSignIn(Ref ref) => PasswordSignInService(ref);

@riverpod
GoogleSignInRepository googleSignInRepository(Ref ref) {
  return GoogleSignInRepositoryImpl(GoogleSignInDataSource());
}

@riverpod
AuthProviderService googleSignIn(Ref ref) => GoogleSignInService(ref);

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  Future<AsyncValue<void>> signUp(
    String userName,
    String email,
    String password,
  ) async {
    return AsyncValue.guard(
      () => ref.read(passwordSignInProvider).signUp(userName, email, password),
    );
  }

  Future<AsyncValue<void>> signInWithPassword(
    String userName,
    String password,
  ) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(passwordSignInProvider).signIn(userName, password);
      return await ref.read(userRepositoryProvider).getCurrent();
    });

    return state.whenData((_) {});
  }

  Future<AsyncValue<void>> signInGoogle() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      // Use AuthController's ref (keepAlive) directly to avoid
      // googleSignInProvider being disposed during the OAuth popup
      final tokens = await ref.read(googleSignInRepositoryProvider).signIn();
      await ref
          .read(accessTokenStateProvider.notifier)
          .persistTokens(tokens.$1, refreshToken: tokens.$2);
      return await ref.read(userRepositoryProvider).getCurrent();
    });

    return state.whenData((_) {});
  }

  Future<void> signOut() async {
    await ref.read(accessTokenStateProvider.notifier).clearTokens();
    state = const AsyncData(null);
  }

  @override
  FutureOr<User?> build() async {
    final tokenRepo = ref.read(tokenRepositoryProvider);
    final accessToken = await tokenRepo.accessToken;

    if (accessToken == null) return null;

    return await ref.read(userRepositoryProvider).getCurrent();
  }
}
