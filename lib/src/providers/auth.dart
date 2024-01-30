import 'package:dio/dio.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:playchess2earn/src/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth.g.dart';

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

@riverpod
SignInRepository signInRepository(SignInRepositoryRef ref) =>
    SignInRepository(ref);

@riverpod
PasswordSignInService passwordSignIn(PasswordSignInRef ref) =>
    PasswordSignInService(ref);

@riverpod
GoogleSignInRepository googleSignInRepository(GoogleSignInRepositoryRef ref) =>
    GoogleSignInRepository(ref);

@riverpod
AuthProviderService googleSignIn(GoogleSignInRef ref) =>
    GoogleSignInService(ref);

@riverpod
class AuthController extends _$AuthController {
  Future<AsyncValue<void>> signUp(
      String userName, String email, String password) async {
    return AsyncValue.guard(
      () => ref.read(passwordSignInProvider).signUp(
            userName,
            email,
            password,
          ),
    );
  }

  Future<AsyncValue<void>> signInWithPassword(
      String userName, String password) async {
    state = const AsyncLoading();

    return AsyncValue.guard(
      () async {
        await ref.read(passwordSignInProvider).signIn(userName, password);

        ref.invalidateSelf();
      },
    );
  }

  Future<AsyncValue<void>> signInGoogle() async {
    state = const AsyncLoading();

    return AsyncValue.guard(
      () async {
        await ref.read(googleSignInProvider).signIn();

        ref.invalidateSelf();
      },
    );
  }

  Future<AsyncValue<void>> signOut() async {
    state = const AsyncValue.data(null);

    return AsyncValue.guard(
      () async =>
          await ref.read(accessTokenStateProvider.notifier).clearTokens(),
    );
  }

  @override
  FutureOr<User?> build() async {
    final tokenRepo = ref.watch(tokenRepositoryProvider);
    final userRepo = ref.watch(userRepositoryProvider);
    final maybeAuthenticated = (await tokenRepo.accessToken) != null;

    if (maybeAuthenticated) {
      try {
        return await userRepo.getCurrent();
      } catch (error) {
        return null;
      }
    }

    return null;
  }
}
