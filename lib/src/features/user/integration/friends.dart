// Public cross-feature hooks to refresh the friends lists. Consumer: the
// notifications feature invalidates these after a friend request is accepted or
// declined (from the bell), and when an accepted/incoming-request notification
// arrives over STOMP, so the profile's friends and incoming-request lists don't
// go stale.
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Invalidate every cached accepted-friends list so it refetches.
void refreshFriends(Ref ref) => ref.invalidate(friendsProvider);

/// Invalidate the signed-in user's incoming friend-requests list.
void refreshFriendRequests(Ref ref) => ref.invalidate(friendRequestsProvider);

/// Invalidate the viewer's friendship-status for every profile so the profile
/// action button refetches (e.g. flips to "Friends" when a request is accepted).
void refreshFriendStatus(Ref ref) => ref.invalidate(friendshipStatusProvider);
