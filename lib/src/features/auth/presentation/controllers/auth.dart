import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/token_repository.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth.g.dart';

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

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  Future<AsyncValue<void>> signUp(
    String userName,
    String email,
    String password,
  ) async {
    return AsyncValue.guard(
      () => ref
          .read(signUpWithPasswordUseCaseProvider)
          .call(userName, email, password),
    );
  }

  Future<AsyncValue<void>> signInWithPassword(
    String userName,
    String password,
  ) async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref
          .read(signInWithPasswordUseCaseProvider)
          .call(userName, password),
    );

    return state.whenData((_) {});
  }

  Future<AsyncValue<void>> signInGoogle() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(
      () => ref.read(signInWithGoogleUseCaseProvider).call(),
    );

    return state.whenData((_) {});
  }

  Future<void> signOut() async {
    await ref.read(signOutUseCaseProvider).call();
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
