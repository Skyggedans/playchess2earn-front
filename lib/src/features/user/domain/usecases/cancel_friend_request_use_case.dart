import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class CancelFriendRequestUseCase {
  const CancelFriendRequestUseCase({required this._repository});

  final FriendRepository _repository;

  Future<void> call({required int userId}) =>
      _repository.cancelRequest(userId: userId);
}
