import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/user/data/api/ratings_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/rating_repository_impl.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/rating_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_daily_activity_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_profile_stats_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_user_rating_series_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ratings_provider.g.dart';

/// The `/user/{id}/ratings` and `/user/{id}/rating-history` endpoints are public
/// reads, so the repository uses the plain (unauthenticated) Dio.
@riverpod
RatingRepository ratingRepository(Ref ref) => RatingRepositoryImpl(
  api: RatingsApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetProfileStatsUseCase getProfileStatsUseCase(Ref ref) =>
    GetProfileStatsUseCase(repository: ref.read(ratingRepositoryProvider));

@riverpod
GetUserRatingSeriesUseCase getUserRatingSeriesUseCase(Ref ref) =>
    GetUserRatingSeriesUseCase(repository: ref.read(ratingRepositoryProvider));

/// A profile user's per-(variant, speed) ratings paired with each category's
/// rating history — the data backing the profile rating card.
@riverpod
Future<List<UserRatingSeries>> userRatingSeries(Ref ref, int userId) =>
    ref.read(getUserRatingSeriesUseCaseProvider).call(userId: userId);

/// The detailed statistics panel for a profile, in one rating category or
/// across all of them.
///
/// Its own request rather than a slice of [userRatingSeries]: the panel is far
/// heavier than the card above it (it walks the whole game history), and it
/// follows the card's mode selector, so it is re-fetched when the card is not.
@riverpod
Future<ProfileStats> profileStats(
  Ref ref,
  int userId, {
  GameVariant? variant,
  GameSpeedClass? speed,
}) => ref
    .read(getProfileStatsUseCaseProvider)
    .call(userId: userId, variant: variant, speed: speed);

@riverpod
GetDailyActivityUseCase getDailyActivityUseCase(Ref ref) =>
    GetDailyActivityUseCase(repository: ref.watch(ratingRepositoryProvider));

/// Finished games per UTC day under the rating chart (EG-812): the last
/// [days] days, in the category the card's tab is showing, or every game when
/// [variant] and [speed] are both null.
@riverpod
Future<List<DailyActivity>> profileDailyActivity(
  Ref ref,
  int userId, {
  required int days,
  GameVariant? variant,
  GameSpeedClass? speed,
}) => ref
    .watch(getDailyActivityUseCaseProvider)
    .call(userId: userId, days: days, variant: variant, speed: speed);
