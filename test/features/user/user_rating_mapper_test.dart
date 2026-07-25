import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_rating_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/user_rating.dart';

void main() {
  test('correspondence folds to classical and epoch decodes to DateTime', () {
    const model = UserRatingModel(
      variant: GameModelVariant.CLASSIC,
      speed: GameModelSpeed.CORRESPONDENCE,
      rating: 1500,
      rd: 60,
      volatility: 0.06,
      gamesCount: 3,
      peak: 1520,
      lowest: 1480,
      lastPlayedAt: 1700000000000,
    );

    final entity = userRatingModelToEntity(model);

    expect(entity.variant, GameVariant.classic);
    expect(entity.speed, GameSpeedClass.classical);
    expect(entity.peak, 1520);
    expect(
      entity.lastPlayedAt,
      DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
  });

  test('null lastPlayedAt stays null', () {
    const model = UserRatingModel(
      variant: GameModelVariant.ATOMIC,
      speed: GameModelSpeed.BLITZ,
      rating: 1500,
      rd: 350,
      volatility: 0.06,
      gamesCount: 0,
      peak: 1500,
      lowest: 1500,
    );

    expect(userRatingModelToEntity(model).lastPlayedAt, isNull);
  });

  test('rating history point decodes its timestamp', () {
    const model = RatingHistoryPointModel(
      rating: 1510,
      rd: 55,
      createdAt: 1700000000000,
    );

    final point = ratingHistoryPointModelToEntity(model);

    expect(point.rating, 1510);
    expect(point.at, DateTime.fromMillisecondsSinceEpoch(1700000000000));
  });
}
