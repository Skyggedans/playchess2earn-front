import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'user.g.dart';

@riverpod
UserRepository userRepository(UserRepositoryRef ref) => UserRepository(ref);
