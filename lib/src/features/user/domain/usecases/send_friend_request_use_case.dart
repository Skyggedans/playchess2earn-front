import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class SendFriendRequestUseCase {
  const SendFriendRequestUseCase({required this._repository});

  final FriendRepository _repository;

  Future<void> call({required int userId}) =>
      _repository.sendRequest(userId: userId);
}
