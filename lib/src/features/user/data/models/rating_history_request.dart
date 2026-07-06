// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'rating_history_request.freezed.dart';
part 'rating_history_request.g.dart';

/// Query model for `GET /user/{id}/rating-history` — the (variant, speed)
/// category selector. Its `toJson` serializes the enums to their backend names
/// (`CLASSIC`, `BULLET`, …), which Retrofit spreads as query parameters.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class RatingHistoryRequestModel with _$RatingHistoryRequestModel {
  const factory RatingHistoryRequestModel({
    required GameModelVariant variant,
    required GameModelSpeed speed,
  }) = _RatingHistoryRequestModel;
}
