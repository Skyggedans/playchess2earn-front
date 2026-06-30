import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class AcceptFriendUseCase {
  const AcceptFriendUseCase({required this._repository});

  final FriendRepository _repository;

  Future<void> call({required int userId}) =>
      _repository.accept(userId: userId);
}
