import 'package:playchess2earn/src/features/user/domain/repositories/follow_repository.dart';

class UnfollowUseCase {
  const UnfollowUseCase({required this._repository});

  final FollowRepository _repository;

  Future<void> call({required int userId}) =>
      _repository.unfollow(userId: userId);
}
