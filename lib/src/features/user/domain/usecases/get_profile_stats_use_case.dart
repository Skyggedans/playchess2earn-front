import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/rating_repository.dart';

/// The profile's detailed statistics, for one rating category or across all.
class GetProfileStatsUseCase {
  const GetProfileStatsUseCase({required this._repository});

  final RatingRepository _repository;

  Future<ProfileStats> call({
    required int userId,
    GameVariant? variant,
    GameSpeedClass? speed,
  }) => _repository.getStats(userId: userId, variant: variant, speed: speed);
}
