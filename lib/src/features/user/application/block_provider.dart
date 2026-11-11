import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/data/api/blocks_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/block_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/block.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/block_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/block_user_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_blocked_users_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/unblock_user_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'block_provider.g.dart';

@riverpod
BlockRepository blockRepository(Ref ref) => BlockRepositoryImpl(
  api: BlocksApi(ref.watch(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
BlockUserUseCase blockUserUseCase(Ref ref) =>
    BlockUserUseCase(repository: ref.watch(blockRepositoryProvider));

@riverpod
UnblockUserUseCase unblockUserUseCase(Ref ref) =>
    UnblockUserUseCase(repository: ref.watch(blockRepositoryProvider));

@riverpod
GetBlockedUsersUseCase getBlockedUsersUseCase(Ref ref) =>
    GetBlockedUsersUseCase(repository: ref.watch(blockRepositoryProvider));

/// Everyone the signed-in viewer has blocked, newest first (EG-734).
///
/// A personal, hand-curated set, so it comes back whole. Nobody signed in has
/// blocked nobody, and is not sent to an endpoint that would answer 401.
@riverpod
Future<List<BlockedUser>> blockedUsers(Ref ref) async {
  final viewer = await ref.watch(currentUserProvider.future);

  if (viewer == null) return const [];

  return ref.watch(getBlockedUsersUseCaseProvider).call();
}

/// The ids of the players the viewer has blocked — what a chat room and the
/// profile menu ask. Empty until the list has loaded, and when it cannot be:
/// a failed read hides nobody rather than everybody.
@riverpod
Set<int> blockedUserIds(Ref ref) => {
  for (final user
      in ref.watch(blockedUsersProvider).value ?? const <BlockedUser>[])
    user.id,
};

/// Blocking and unblocking; each re-reads the list so every screen built on
/// it — the profile menu, the settings list, the chat rooms — agrees.
///
/// keepAlive for the same reason as `FollowActions`: fired from
/// `ref.read(...notifier)` with nothing listening, an autoDispose notifier
/// would be disposed while the request was still in the air.
@Riverpod(keepAlive: true)
class BlockActions extends _$BlockActions {
  @override
  void build() {}

  Future<void> block(int userId) async {
    await ref.read(blockUserUseCaseProvider).call(userId: userId);

    ref.invalidate(blockedUsersProvider);
    // The server ends a friendship or a request with the block, so what the
    // profile's friend button was showing is no longer true.
    ref.invalidate(friendshipStatusProvider(userId));
  }

  Future<void> unblock(int userId) async {
    await ref.read(unblockUserUseCaseProvider).call(userId: userId);

    ref.invalidate(blockedUsersProvider);
  }
}
