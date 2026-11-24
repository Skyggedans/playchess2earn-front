import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/api/ratings_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/daily_activity_mapper.dart';
import 'package:playchess2earn/src/features/user/data/mappers/profile_stats_mapper.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_rating_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/daily_activity.dart';
import 'package:playchess2earn/src/features/user/data/models/rating_history_request.dart';
import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/rating_repository.dart';

class RatingRepositoryImpl implements RatingRepository {
  RatingRepositoryImpl({required this._api});

  final RatingsApi _api;

  @override
  Future<List<UserRating>> getRatings({required int userId}) async {
    final models = await _api.getRatings(userId: userId);

    return models.map(userRatingModelToEntity).toList();
  }

  @override
  Future<ProfileStats> getStats({
    required int userId,
    GameVariant? variant,
    GameSpeedClass? speed,
  }) async {
    // Together or not at all: the server reads "across every category" from
    // both being absent, and one without the other would silently be that too.
    final request = variant == null || speed == null
        ? null
        : RatingHistoryRequestModel(
            variant: variant.toModel(),
            speed: speed.toModel(),
          );

    final model = await _api.getStats(userId: userId, request: request);

    return profileStatsModelToEntity(model);
  }

  @override
  Future<List<RatingHistoryPoint>> getRatingHistory({
    required int userId,
    required GameVariant variant,
    required GameSpeedClass speed,
  }) async {
    final models = await _api.getRatingHistory(
      userId: userId,
      request: RatingHistoryRequestModel(
        variant: variant.toModel(),
        speed: speed.toModel(),
      ),
    );

    return models.map(ratingHistoryPointModelToEntity).toList();
  }

  @override
  Future<List<DailyActivity>> getDailyActivity({
    required int userId,
    required int days,
    GameVariant? variant,
    GameSpeedClass? speed,
  }) async {
    final models = await _api.getDailyActivity(
      userId: userId,
      request: DailyActivityRequestModel(
        days: days,
        variant: variant?.toModel(),
        speed: speed?.toModel(),
      ),
    );

    return models.map(dailyActivityModelToEntity).toList();
  }
}
