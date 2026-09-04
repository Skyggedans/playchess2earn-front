import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_performance.freezed.dart';
part 'user_performance.g.dart';

/// Wire model for one chart slice — mirrors the backend
/// `PerformanceBucketDto`.
@Freezed(copyWith: false, equal: false)
abstract class PerformanceBucketModel with _$PerformanceBucketModel {
  const factory PerformanceBucketModel({
    required int startAt,
    required double net,
  }) = _PerformanceBucketModel;

  factory PerformanceBucketModel.fromJson(Map<String, dynamic> json) =>
      _$PerformanceBucketModelFromJson(json);
}

/// Wire model for a player's own window of results — mirrors the backend
/// `GamePerformanceDto`.
///
/// The period comes back as the uppercase enum name and the two window bounds
/// as epoch millis; both are decoded at the mapper.
@Freezed(copyWith: false, equal: false)
abstract class UserPerformanceModel with _$UserPerformanceModel {
  const factory UserPerformanceModel({
    required int userId,
    required String period,
    required int windowStart,
    required int windowEnd,
    required double net,
    required double previousNet,
    required int games,
    required int wins,
    required int losses,
    required int draws,
    required int ratingDelta,
    required int rating,
    required int currentWinStreak,
    required int bestWinStreak,
    required List<PerformanceBucketModel> chart,
    int? netPct,
    String? title,
    int? titleRating,
    String? nextTitle,
    int? nextTitleRating,
    double? biggestWin,
  }) = _UserPerformanceModel;

  factory UserPerformanceModel.fromJson(Map<String, dynamic> json) =>
      _$UserPerformanceModelFromJson(json);
}
