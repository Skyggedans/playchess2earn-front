import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Abstract user repository provider. The composition root (main.dart)
/// overrides this with the concrete implementation provided by the user
/// feature, so any feature can read `userRepositoryProvider` without
/// importing `user/data/`.
@Riverpod(keepAlive: true)
UserRepository userRepository(Ref ref) => throw UnimplementedError(
  'userRepositoryProvider has no default implementation. '
  'Override it in main.dart by delegating to the user feature.',
);
