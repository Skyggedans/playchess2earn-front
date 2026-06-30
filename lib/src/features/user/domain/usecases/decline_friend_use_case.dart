import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';

class DeclineFriendUseCase {
  const DeclineFriendUseCase({required this._repository});

  final FriendRepository _repository;

  Future<void> call({required int userId}) =>
      _repository.decline(userId: userId);
}
