import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/data/api/ratings_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_rating_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/rating_history_request.dart';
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
}
