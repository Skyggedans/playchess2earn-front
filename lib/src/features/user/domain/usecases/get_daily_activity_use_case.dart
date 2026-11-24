import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/rating_repository.dart';

/// The per-day game counts under the profile's rating chart.
class GetDailyActivityUseCase {
  const GetDailyActivityUseCase({required this._repository});

  final RatingRepository _repository;

  Future<List<DailyActivity>> call({
    required int userId,
    required int days,
    GameVariant? variant,
    GameSpeedClass? speed,
  }) => _repository.getDailyActivity(
    userId: userId,
    days: days,
    variant: variant,
    speed: speed,
  );
}
