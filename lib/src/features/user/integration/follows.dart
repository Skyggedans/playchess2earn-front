// Public cross-feature hooks to refresh follow state. Consumer: the
// notifications feature invalidates these when a FOLLOWED notification arrives
// over STOMP, so the recipient's follower count and follow buttons refetch.
import 'package:playchess2earn/src/features/user/application/follow_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

// The tournament page's "Following" card reads the viewer's follow list, and
// the game screen's audience stats add up the two players' follower counts.
export 'package:playchess2earn/src/features/user/application/follow_provider.dart'
    show followCountsProvider, followingListProvider;
export 'package:playchess2earn/src/features/user/domain/entities/follow.dart'
    show FollowedUser;

/// Invalidate the viewer's follow-status for every profile so the profile ⋯
/// menu and leaderboard hearts refetch.
void refreshFollowStatus(Ref ref) => ref.invalidate(followStatusProvider);

/// Invalidate every cached follower/following count so the profile stats strip
/// refetches (e.g. after someone starts following the signed-in user).
void refreshFollowCounts(Ref ref) => ref.invalidate(followCountsProvider);
