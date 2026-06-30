// Public cross-feature action: dismiss a friend-request notification when the
// request is resolved from another surface. Consumer: the friends feature
// (accept/decline from the friends list or profile), so the bell card and the
// unread badge clear immediately instead of lingering until a reload.
//
// This is a pure UI-state operation on the notifications controller (no
// repository), so it stays a controller method exposed here — not a use case.
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Remove any open friend-request card from [requesterId] from the live bell.
void dismissFriendshipRequest(Ref ref, int requesterId) => ref
    .read(notificationsControllerProvider.notifier)
    .dismissFriendshipRequest(requesterId);
