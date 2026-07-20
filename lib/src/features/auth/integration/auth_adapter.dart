// Public cross-feature session actions. Consumers: the user feature's profile
// mutations (Settings screen), which must re-fetch the signed-in user after a
// profile save and end the session after the account is closed; and the lockout
// page, whose Log out button is a locked player's only way off the screen.
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';

/// Re-fetch the signed-in user (`GET /user/@me`) so every surface that reads
/// `currentUserProvider` shows the freshly saved values.
void refreshCurrentUser(Ref ref) => ref.invalidate(authControllerProvider);

/// Sign the current user out: clears the stored tokens and resets the
/// app-wide current-user state.
Future<void> signOutCurrentUser(Ref ref) =>
    ref.read(authControllerProvider.notifier).signOut();

/// [signOutCurrentUser] for a widget. A `ConsumerWidget` holds a [WidgetRef],
/// which is a distinct type from a provider's [Ref] and so cannot use the above.
Future<void> signOutCurrentUserFromWidget(WidgetRef ref) =>
    ref.read(authControllerProvider.notifier).signOut();
