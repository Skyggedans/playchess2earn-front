// The viewer's block list, for the features that act on it (EG-734).
// Consumers: chat hides a blocked player's messages from the rooms everybody
// shares; settings lists the blocked players under Privacy, where a block is
// undone.
export 'package:playchess2earn/src/features/user/application/block_provider.dart'
    show blockActionsProvider, blockedUserIdsProvider, blockedUsersProvider;
export 'package:playchess2earn/src/features/user/domain/entities/block.dart'
    show BlockedUser;
