import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/follow_repository.dart';

class GetFollowCountsUseCase {
  const GetFollowCountsUseCase({required this._repository});

  final FollowRepository _repository;

  Future<FollowCounts> call({required int userId}) =>
      _repository.counts(userId: userId);
}
