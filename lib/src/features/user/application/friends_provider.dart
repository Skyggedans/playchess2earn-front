import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/notifications/integration/actions_adapter.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/friends_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/friend_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/accept_friend_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/cancel_friend_request_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/decline_friend_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_friend_requests_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_friends_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_friendship_status_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/remove_friend_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/send_friend_request_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'friends_provider.g.dart';

@riverpod
FriendRepository friendRepository(Ref ref) => FriendRepositoryImpl(
  api: FriendsApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetFriendsUseCase getFriendsUseCase(Ref ref) =>
    GetFriendsUseCase(repository: ref.read(friendRepositoryProvider));

@riverpod
GetFriendRequestsUseCase getFriendRequestsUseCase(Ref ref) =>
    GetFriendRequestsUseCase(repository: ref.read(friendRepositoryProvider));

@riverpod
GetFriendshipStatusUseCase getFriendshipStatusUseCase(Ref ref) =>
    GetFriendshipStatusUseCase(repository: ref.read(friendRepositoryProvider));

@riverpod
SendFriendRequestUseCase sendFriendRequestUseCase(Ref ref) =>
    SendFriendRequestUseCase(repository: ref.read(friendRepositoryProvider));

@riverpod
AcceptFriendUseCase acceptFriendUseCase(Ref ref) =>
    AcceptFriendUseCase(repository: ref.read(friendRepositoryProvider));

@riverpod
CancelFriendRequestUseCase cancelFriendRequestUseCase(Ref ref) =>
    CancelFriendRequestUseCase(repository: ref.read(friendRepositoryProvider));

@riverpod
DeclineFriendUseCase declineFriendUseCase(Ref ref) =>
    DeclineFriendUseCase(repository: ref.read(friendRepositoryProvider));

@riverpod
RemoveFriendUseCase removeFriendUseCase(Ref ref) =>
    RemoveFriendUseCase(repository: ref.read(friendRepositoryProvider));

/// A user's accepted friends. The signed-in viewer gets mutuals flagged.
@riverpod
Future<List<Friend>> friends(Ref ref, int userId) =>
    ref.read(getFriendsUseCaseProvider).call(userId: userId);

/// The signed-in user's incoming friend requests.
@riverpod
Future<List<FriendRequest>> friendRequests(Ref ref) =>
    ref.read(getFriendRequestsUseCaseProvider).call();

/// The signed-in viewer's relationship to [userId] — drives the profile action
/// button. NONE for anonymous viewers (the endpoint is public).
@riverpod
Future<FriendshipRelation> friendshipStatus(Ref ref, int userId) =>
    ref.read(getFriendshipStatusUseCaseProvider).call(userId: userId);

/// Friend mutations (send / accept / decline / remove); each refreshes the
/// affected lists so the UI reflects the new state.
///
/// keepAlive: actions are fired from `ref.read(...notifier)` with no listener,
/// so an autoDispose notifier would be disposed before the awaited request
/// completes — making the post-await `ref.invalidate(...)` no-op and leaving the
/// lists stale until a manual reload. Keeping it alive keeps the ref valid.
@Riverpod(keepAlive: true)
class FriendActions extends _$FriendActions {
  @override
  void build() {}

  Future<void> sendRequest(int userId) async {
    await ref.read(sendFriendRequestUseCaseProvider).call(userId: userId);

    _invalidate();
  }

  Future<void> accept(int userId) async {
    await ref.read(acceptFriendUseCaseProvider).call(userId: userId);

    dismissFriendshipRequest(ref, userId);
    _invalidate();
  }

  Future<void> decline(int userId) async {
    await ref.read(declineFriendUseCaseProvider).call(userId: userId);

    dismissFriendshipRequest(ref, userId);
    _invalidate();
  }

  /// Withdraws a request this user sent.
  ///
  /// Not [decline], which answers somebody else's request: the row is the same
  /// row, but "I changed my mind" and "no thank you" are different events, and
  /// only the second one tells the other side anything.
  Future<void> cancelRequest(int userId) async {
    await ref.read(cancelFriendRequestUseCaseProvider).call(userId: userId);

    _invalidate();
  }

  Future<void> remove(int userId) async {
    await ref.read(removeFriendUseCaseProvider).call(userId: userId);

    _invalidate();
  }

  void _invalidate() {
    ref.invalidate(friendsProvider);
    ref.invalidate(friendRequestsProvider);
    ref.invalidate(friendshipStatusProvider);
  }
}
