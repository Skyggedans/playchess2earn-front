import 'package:playchess2earn/src/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_controller_provider.g.dart';

@riverpod
class AuthController extends _$AuthController {
  Future<void> signInGoogle() async {
    final googleSignIn = ref.read(googleSignInProvider);

    state = const AsyncLoading();
    state = await AsyncValue.guard(googleSignIn.signIn);
  }

  void signOut() async {
    final googleSignIn = ref.read(googleSignInProvider);

    state = const AsyncLoading();

    if (await googleSignIn.isSignedIn) {
      state = await AsyncValue.guard(googleSignIn.signOut);
    }
  }

  @override
  FutureOr<void> build() {}
}
