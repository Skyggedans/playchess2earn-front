import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

part 'user_rating.freezed.dart';

/// A user's current standing in one (variant, speed) rating category. Mirrors
/// the backend `UserRatingDto` with the enums decoded at the data boundary.
@Freezed(fromJson: false, toJson: false)
abstract class UserRating with _$UserRating {
  const factory UserRating({
    required GameVariant variant,
    required GameSpeedClass speed,
    required int rating,
    required int rd,
    required int gamesCount,
    required int peak,
    required int lowest,
    required DateTime? lastPlayedAt,
  }) = _UserRating;
}

/// One point on a category's rating-over-time chart.
@Freezed(fromJson: false, toJson: false)
abstract class RatingHistoryPoint with _$RatingHistoryPoint {
  const factory RatingHistoryPoint({
    required int rating,
    required DateTime at,
  }) = _RatingHistoryPoint;
}

/// A category's current standing paired with its full rating history — the unit
/// the profile rating card renders (one tab/line per category).
@Freezed(fromJson: false, toJson: false)
abstract class UserRatingSeries with _$UserRatingSeries {
  const factory UserRatingSeries({
    required UserRating rating,
    required List<RatingHistoryPoint> history,
  }) = _UserRatingSeries;
}
