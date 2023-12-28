import 'package:playchess2earn/src/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'google_signin_provider.g.dart';

@riverpod
SignInService googleSignIn(GoogleSignInRef ref) {
  return GoogleSignInService(ref);
}
