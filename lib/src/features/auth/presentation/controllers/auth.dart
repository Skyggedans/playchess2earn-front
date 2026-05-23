import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth.g.dart';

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

    state = await AsyncValue.guard(() async {
      try {
        final user = await ref
            .read(signInWithPasswordUseCaseProvider)
            .call(userName, password);

        await _reloadAccessTokenState();

        return user;
      } catch (_) {
        await _reloadAccessTokenState();

        rethrow;
      }
    });

    return state.whenData((_) {});
  }

  Future<AsyncValue<void>> signInGoogle() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      try {
        final user = await ref.read(signInWithGoogleUseCaseProvider).call();

        await _reloadAccessTokenState();

        return user;
      } catch (_) {
        await _reloadAccessTokenState();

        rethrow;
      }
    });

    return state.whenData((_) {});
  }

  Future<void> signOut() async {
    await ref.read(signOutUseCaseProvider).call();
    await _reloadAccessTokenState();
    state = const AsyncData(null);
  }

  Future<void> _reloadAccessTokenState() async {
    ref.invalidate(accessTokenStateProvider);
    await ref.read(accessTokenStateProvider.future);
  }

  @override
  FutureOr<User?> build() async {
    final tokenRepo = ref.read(tokenRepositoryProvider);
    final accessToken = await tokenRepo.accessToken;

    if (accessToken == null) return null;

    return await ref.read(userRepositoryProvider).getCurrent();
  }
}
