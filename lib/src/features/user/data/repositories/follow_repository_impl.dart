import 'package:playchess2earn/src/features/user/data/api/follows_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/follow_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/follow_repository.dart';

class FollowRepositoryImpl implements FollowRepository {
  FollowRepositoryImpl({required this._api});

  final FollowsApi _api;

  @override
  Future<void> follow({required int userId}) async {
    await _api.follow(userId: userId);
  }

  @override
  Future<void> unfollow({required int userId}) async {
    await _api.unfollow(userId: userId);
  }

  @override
  Future<bool> status({required int userId}) async {
    final model = await _api.status(userId: userId);

    return model.following;
  }

  @override
  Future<FollowCounts> counts({required int userId}) async {
    final model = await _api.counts(userId: userId);

    return followCountsModelToEntity(model);
  }

  @override
  Future<List<FollowedUser>> following() async {
    final models = await _api.following();

    return followedUsersToEntities(models);
  }
}
