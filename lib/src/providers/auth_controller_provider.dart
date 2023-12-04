import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this.ref) : super(const AsyncData(null));

  final Ref ref;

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
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>((ref) {
  return AuthController(ref);
});
