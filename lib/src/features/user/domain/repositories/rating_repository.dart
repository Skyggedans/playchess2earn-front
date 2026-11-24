import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';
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

  /// Finished games per UTC day over the last [days] days, oldest first, with
  /// the days nobody played left out. [variant] and [speed] each narrow it on
  /// their own.
  Future<List<DailyActivity>> getDailyActivity({
    required int userId,
    required int days,
    GameVariant? variant,
    GameSpeedClass? speed,
  });
}
