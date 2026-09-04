import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/follows_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/follow_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/follow_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/follow_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_follow_counts_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_follow_status_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/unfollow_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'follow_provider.g.dart';

@riverpod
FollowRepository followRepository(Ref ref) => FollowRepositoryImpl(
  api: FollowsApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
FollowUseCase followUseCase(Ref ref) =>
    FollowUseCase(repository: ref.read(followRepositoryProvider));

@riverpod
UnfollowUseCase unfollowUseCase(Ref ref) =>
    UnfollowUseCase(repository: ref.read(followRepositoryProvider));

@riverpod
GetFollowStatusUseCase getFollowStatusUseCase(Ref ref) =>
    GetFollowStatusUseCase(repository: ref.read(followRepositoryProvider));

@riverpod
GetFollowCountsUseCase getFollowCountsUseCase(Ref ref) =>
    GetFollowCountsUseCase(repository: ref.read(followRepositoryProvider));

/// Whether the signed-in viewer follows [userId] — drives the profile ⋯ menu
/// Follow/Following item. false for anonymous viewers (the endpoint is public).
@riverpod
Future<bool> followStatus(Ref ref, int userId) =>
    ref.read(getFollowStatusUseCaseProvider).call(userId: userId);

/// A user's follower / following counts — the profile stats strip overlays the
/// real follower number from this.
@riverpod
Future<FollowCounts> followCounts(Ref ref, int userId) =>
    ref.read(getFollowCountsUseCaseProvider).call(userId: userId);

/// Everyone the signed-in viewer follows.
///
/// A personal, hand-curated set, so it comes back whole rather than paged — the
/// tournament page's "Following" card has to intersect it with the boards in
/// play, not with a page of it.
@riverpod
Future<List<FollowedUser>> followingList(Ref ref) =>
    ref.read(followRepositoryProvider).following();

/// Follow mutations (follow / unfollow); each refreshes the affected user's
/// status and counts so the UI reflects the new state.
///
/// keepAlive: actions are fired from `ref.read(...notifier)` with no listener,
/// so an autoDispose notifier would be disposed before the awaited request
/// completes — making the post-await `ref.invalidate(...)` no-op. Keeping it
/// alive keeps the ref valid.
@Riverpod(keepAlive: true)
class FollowActions extends _$FollowActions {
  @override
  void build() {}

  Future<void> follow(int userId) async {
    await ref.read(followUseCaseProvider).call(userId: userId);

    _invalidate(userId);
  }

  Future<void> unfollow(int userId) async {
    await ref.read(unfollowUseCaseProvider).call(userId: userId);

    _invalidate(userId);
  }

  void _invalidate(int userId) {
    ref.invalidate(followStatusProvider(userId));
    ref.invalidate(followCountsProvider(userId));
    // The list is the same fact as the status, and every card built on it was
    // reading a snapshot from before the tap.
    ref.invalidate(followingListProvider);
  }
}
