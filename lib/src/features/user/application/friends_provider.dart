import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/friends_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/friend_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'friends_provider.g.dart';

@riverpod
FriendsApi friendsApi(Ref ref) =>
    FriendsApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl);

/// A user's accepted friends. The signed-in viewer gets mutuals flagged.
@riverpod
Future<List<Friend>> friends(Ref ref, int userId) async {
  final models = await ref.read(friendsApiProvider).getFriends(userId: userId);

  return models.map(friendModelToEntity).toList();
}

/// The signed-in user's incoming friend requests.
@riverpod
Future<List<FriendRequest>> friendRequests(Ref ref) async {
  final models = await ref.read(friendsApiProvider).getRequests();

  return models.map(friendRequestModelToEntity).toList();
}

/// Friend mutations (send / accept / decline / remove); each refreshes the
/// affected lists so the UI reflects the new state.
@riverpod
class FriendActions extends _$FriendActions {
  @override
  void build() {}

  Future<void> sendRequest(int userId) async {
    await ref.read(friendsApiProvider).sendRequest(userId: userId);

    _invalidate();
  }

  Future<void> accept(int userId) async {
    await ref.read(friendsApiProvider).accept(userId: userId);

    _invalidate();
  }

  Future<void> decline(int userId) async {
    await ref.read(friendsApiProvider).decline(userId: userId);

    ref.invalidate(friendRequestsProvider);
  }

  Future<void> remove(int userId) async {
    await ref.read(friendsApiProvider).remove(userId: userId);

    ref.invalidate(friendsProvider);
  }

  void _invalidate() {
    ref.invalidate(friendsProvider);
    ref.invalidate(friendRequestsProvider);
  }
}
