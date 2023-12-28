import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'signin_repository_provider.g.dart';

@riverpod
SignInRepository signInRepository(SignInRepositoryRef ref) {
  return SignInRepository(ref);
}
