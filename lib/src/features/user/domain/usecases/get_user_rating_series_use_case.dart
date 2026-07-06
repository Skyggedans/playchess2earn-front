import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/rating_repository.dart';

class GetUserRatingSeriesUseCase {
  const GetUserRatingSeriesUseCase({required this._repository});

  final RatingRepository _repository;

  Future<List<UserRatingSeries>> call({required int userId}) async {
    final ratings = await _repository.getRatings(userId: userId);

    return Future.wait(
      ratings.map((rating) async {
        final history = await _repository.getRatingHistory(
          userId: userId,
          variant: rating.variant,
          speed: rating.speed,
        );

        return UserRatingSeries(rating: rating, history: history);
      }),
    );
  }
}
