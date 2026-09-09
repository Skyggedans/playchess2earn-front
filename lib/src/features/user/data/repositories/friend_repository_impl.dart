import 'package:playchess2earn/src/features/user/data/api/friends_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/friend_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/friend.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class FriendRepositoryImpl implements FriendRepository {
  FriendRepositoryImpl({required this._api});

  final FriendsApi _api;

  @override
  Future<void> accept({required int userId}) async {
    await _api.accept(userId: userId);
  }

  @override
  Future<void> cancelRequest({required int userId}) async {
    await _api.cancelRequest(userId: userId);
  }

  @override
  Future<void> decline({required int userId}) async {
    await _api.decline(userId: userId);
  }

  @override
  Future<List<Friend>> getFriends({required int userId}) async {
    final models = await _api.getFriends(userId: userId);

    return models.map(friendModelToEntity).toList();
  }

  @override
  Future<List<FriendRequest>> getRequests() async {
    final models = await _api.getRequests();

    return models.map(friendRequestModelToEntity).toList();
  }

  @override
  Future<void> remove({required int userId}) async {
    await _api.remove(userId: userId);
  }

  @override
  Future<void> sendRequest({required int userId}) async {
    await _api.sendRequest(userId: userId);
  }

  @override
  Future<FriendshipRelation> status({required int userId}) async {
    final model = await _api.status(userId: userId);

    return _relationFromModel(model.relation);
  }

  FriendshipRelation _relationFromModel(FriendStatusModelRelation relation) =>
      switch (relation) {
        .NONE => .none,
        .OUTGOING_PENDING => .outgoingPending,
        .INCOMING_PENDING => .incomingPending,
        .FRIENDS => .friends,
      };
}
