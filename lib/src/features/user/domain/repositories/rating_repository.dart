import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';

abstract interface class RatingRepository {
  /// The detailed statistics panel. [variant] and [speed] narrow it to one
  /// category; both null means across all of them.
  Future<ProfileStats> getStats({
    required int userId,
    GameVariant? variant,
    GameSpeedClass? speed,
  });

  Future<List<UserRating>> getRatings({required int userId});

  Future<List<RatingHistoryPoint>> getRatingHistory({
    required int userId,
    required GameVariant variant,
    required GameSpeedClass speed,
  });
}
