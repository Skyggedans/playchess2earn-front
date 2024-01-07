import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:playchess2earn/src/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'google_signin_provider.g.dart';

@riverpod
GoogleSignInRepository googleSignInRepository(GoogleSignInRepositoryRef ref) {
  return GoogleSignInRepository(ref);
}

@riverpod
AuthProviderService googleSignIn(GoogleSignInRef ref) {
  return GoogleSignInService(ref);
}
