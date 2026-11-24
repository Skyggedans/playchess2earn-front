// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'daily_activity.freezed.dart';
part 'daily_activity.g.dart';

/// Wire model for one day of `GET /user/{id}/daily-activity` — mirrors the
/// backend `ProfileActivityDayDto`. [date] is the ISO `yyyy-MM-dd` UTC day.
@Freezed(copyWith: false, equal: false)
abstract class DailyActivityModel with _$DailyActivityModel {
  const factory DailyActivityModel({
    required String date,
    required int staked,
    required int rated,
    required int casual,
  }) = _DailyActivityModel;

  factory DailyActivityModel.fromJson(Map<String, dynamic> json) =>
      _$DailyActivityModelFromJson(json);
}

/// Query model for `GET /user/{id}/daily-activity`: the period in days and,
/// optionally, the category it is narrowed to. Each of [variant] and [speed]
/// narrows on its own, so a variant tab that spans several clocks counts all
/// of them.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class DailyActivityRequestModel with _$DailyActivityRequestModel {
  @JsonSerializable(includeIfNull: false, createFactory: false)
  const factory DailyActivityRequestModel({
    required int days,
    GameModelVariant? variant,
    GameModelSpeed? speed,
  }) = _DailyActivityRequestModel;
}
