import 'package:playchess2earn/src/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'password_signin_provider.g.dart';

@riverpod
PasswordSignInService passwordSignIn(PasswordSignInRef ref) {
  return PasswordSignInService(ref);
}
