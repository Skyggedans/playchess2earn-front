import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';

abstract interface class FriendRepository {
  Future<void> accept({required int userId});

  /// Withdraws a request the viewer sent and the other side has not answered.
  Future<void> cancelRequest({required int userId});

  Future<void> decline({required int userId});

  Future<List<Friend>> getFriends({required int userId});

  Future<List<FriendRequest>> getRequests();

  Future<void> remove({required int userId});

  Future<void> sendRequest({required int userId});

  Future<FriendshipRelation> status({required int userId});
}
