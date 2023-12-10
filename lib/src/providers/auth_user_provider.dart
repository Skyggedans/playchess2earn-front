import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_user_provider.g.dart';

@riverpod
Stream<AuthUser?> authUser(AuthUserRef ref) {
  final authUserStream = ref.watch(googleAuthUserProvider);

  return authUserStream;
}
