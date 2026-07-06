import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/user/data/api/ratings_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/rating_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/rating_repository.dart';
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
GetUserRatingSeriesUseCase getUserRatingSeriesUseCase(Ref ref) =>
    GetUserRatingSeriesUseCase(repository: ref.read(ratingRepositoryProvider));

/// A profile user's per-(variant, speed) ratings paired with each category's
/// rating history — the data backing the profile rating card.
@riverpod
Future<List<UserRatingSeries>> userRatingSeries(Ref ref, int userId) =>
    ref.read(getUserRatingSeriesUseCaseProvider).call(userId: userId);
