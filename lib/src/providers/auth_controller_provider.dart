import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_controller_provider.g.dart';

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
