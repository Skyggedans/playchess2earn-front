import 'package:playchess2earn/src/features/user/domain/repositories/follow_repository.dart';

class GetFollowStatusUseCase {
  const GetFollowStatusUseCase({required this._repository});

  final FollowRepository _repository;

  Future<bool> call({required int userId}) =>
      _repository.status(userId: userId);
}
