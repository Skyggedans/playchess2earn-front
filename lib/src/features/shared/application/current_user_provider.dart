import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'current_user_provider.g.dart';

/// Abstract current-user snapshot. The composition root (main.dart) overrides
/// this with a concrete implementation that delegates to `auth/application`,
/// so non-auth features can read the signed-in user without depending on auth.
@Riverpod(keepAlive: true)
Future<User?> currentUser(Ref ref) => throw UnimplementedError(
  'currentUserProvider has no default implementation. '
  'Override it in main.dart by delegating to authControllerProvider.',
);
