// Public cross-feature session actions. Consumers: the user feature's profile
// mutations (Settings screen), which must re-fetch the signed-in user after a
// profile save and end the session after the account is closed.
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Re-fetch the signed-in user (`GET /user/@me`) so every surface that reads
/// `currentUserProvider` shows the freshly saved values.
void refreshCurrentUser(Ref ref) => ref.invalidate(authControllerProvider);

/// Sign the current user out: clears the stored tokens and resets the
/// app-wide current-user state.
Future<void> signOutCurrentUser(Ref ref) =>
    ref.read(authControllerProvider.notifier).signOut();
