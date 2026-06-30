import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class GetFriendRequestsUseCase {
  const GetFriendRequestsUseCase({required this._repository});

  final FriendRepository _repository;

  Future<List<FriendRequest>> call() => _repository.getRequests();
}
