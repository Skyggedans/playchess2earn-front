import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';

abstract interface class FollowRepository {
  Future<void> follow({required int userId});

  Future<void> unfollow({required int userId});

  /// Whether the signed-in viewer follows [userId] (false for anonymous).
  Future<bool> status({required int userId});

  Future<FollowCounts> counts({required int userId});

  /// Everyone the signed-in viewer follows.
  Future<List<FollowedUser>> following();
}
