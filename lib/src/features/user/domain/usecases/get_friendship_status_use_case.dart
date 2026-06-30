import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class GetFriendshipStatusUseCase {
  const GetFriendshipStatusUseCase({required this._repository});

  final FriendRepository _repository;

  Future<FriendshipRelation> call({required int userId}) =>
      _repository.status(userId: userId);
}
