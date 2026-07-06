// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'user_rating.freezed.dart';
part 'user_rating.g.dart';

/// Wire model for a user's current Glicko-2 standing in one (variant, speed)
/// category — mirrors the backend `UserRatingDto`.
@Freezed(copyWith: false, equal: false)
abstract class UserRatingModel with _$UserRatingModel {
  const factory UserRatingModel({
    required GameModelVariant variant,
    required GameModelSpeed speed,
    required int rating,
    required int rd,
    required double volatility,
    required int gamesCount,
    required int peak,
    required int lowest,
    int? lastPlayedAt,
  }) = _UserRatingModel;

  factory UserRatingModel.fromJson(Map<String, dynamic> json) =>
      _$UserRatingModelFromJson(json);
}

/// Wire model for one point on a category's rating-over-time chart — mirrors the
/// backend `RatingHistoryPointDto`.
@Freezed(copyWith: false, equal: false)
abstract class RatingHistoryPointModel with _$RatingHistoryPointModel {
  const factory RatingHistoryPointModel({
    required int rating,
    required int rd,
    required int createdAt,
  }) = _RatingHistoryPointModel;

  factory RatingHistoryPointModel.fromJson(Map<String, dynamic> json) =>
      _$RatingHistoryPointModelFromJson(json);
}
