import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class GetFriendsUseCase {
  const GetFriendsUseCase({required this._repository});

  final FriendRepository _repository;

  Future<List<Friend>> call({required int userId}) =>
      _repository.getFriends(userId: userId);
}
