// Public cross-feature actions: dismiss a notification card when the thing it
// offers to resolve is resolved from another surface. Consumers: the friends
// feature (accept/decline from the friends list or profile) and the profile's
// challenges panel, so the bell card and the unread badge clear immediately
// instead of lingering until a reload.
//
// These are pure UI-state operations on the notifications controller (no
// repository), so they stay controller methods exposed here — not use cases.
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Remove any open friend-request card from [requesterId] from the live bell.
void dismissFriendshipRequest(Ref ref, int requesterId) => ref
    .read(notificationsControllerProvider.notifier)
    .dismissFriendshipRequest(requesterId);

/// Remove any open challenge-invite card for [lobbyGameId] from the live bell.
void dismissChallenge(Ref ref, String lobbyGameId) => ref
    .read(notificationsControllerProvider.notifier)
    .dismissChallenge(lobbyGameId);
