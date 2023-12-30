import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_controller_provider.g.dart';

@riverpod
class AuthController extends _$AuthController {
  Future<AsyncValue<void>> signUp(
      String userName, String email, String password) async {
    final userService = ref.read(passwordSignInProvider);

    return AsyncValue.guard(
      () => userService.signUp(
        userName,
        email,
        password,
      ),
    );
  }

  Future<AsyncValue<void>> signInWithPassword(
      String userName, String password) async {
    final passwordSignIn = ref.read(passwordSignInProvider);

    state = const AsyncLoading();

    return AsyncValue.guard(() async {
      await passwordSignIn.signIn(userName, password);

      ref.invalidateSelf();
    });
  }

  Future<AsyncValue<void>> signInGoogle() async {
    final googleSignIn = ref.read(googleSignInProvider);

    state = const AsyncLoading();

    return AsyncValue.guard(() async {
      await googleSignIn.signIn();

      ref.invalidateSelf();
    });
  }

  Future<AsyncValue<void>> signOut() async {
    final passwordSignIn = ref.read(passwordSignInProvider);
    // final googleSignIn = ref.read(googleSignInProvider);

    state = const AsyncValue.data(null);

    return AsyncValue.guard(() async {
      // if (await googleSignIn.isSignedIn) {
      //   await googleSignIn.signOut();
      // }

      await passwordSignIn.signOut();
    });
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
