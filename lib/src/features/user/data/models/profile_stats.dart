// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile_stats.freezed.dart';
part 'profile_stats.g.dart';

/// Wire model for `GET /user/{id}/stats` — mirrors the backend
/// `ProfileStatsDto`.
///
/// The server omits nulls, so every figure that can be unanswerable is nullable
/// here and every count defaults to zero. A field that is absent means "cannot
/// be answered", and the panel draws a dash for it — never a zero, which would
/// be a different claim.
@Freezed(copyWith: false, equal: false)
abstract class ProfileStatsModel with _$ProfileStatsModel {
  const factory ProfileStatsModel({
    int? rating,
    int? deviation,
    @Default(false) bool isProvisional,
    int? progressionLast12,
    @Default(ProfileGamesModel()) ProfileGamesModel games,
    @Default(ProfileResultsModel()) ProfileResultsModel results,
    @Default(ProfileExtremesModel()) ProfileExtremesModel extremes,
    @Default(<ProfileStatGameModel>[]) List<ProfileStatGameModel> bestVictories,
    @Default(<ProfileStatGameModel>[]) List<ProfileStatGameModel> worstDefeats,
  }) = _ProfileStatsModel;

  factory ProfileStatsModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileStatsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ProfileGamesModel with _$ProfileGamesModel {
  const factory ProfileGamesModel({
    @Default(0) int total,
    @Default(0) int rated,
    @Default(0) int tournament,
    @Default(0) int casual,
    @Default(0) int timePlayedMs,
  }) = _ProfileGamesModel;

  factory ProfileGamesModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileGamesModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ProfileResultsModel with _$ProfileResultsModel {
  const factory ProfileResultsModel({
    @Default(0) int wins,
    @Default(0) int draws,
    @Default(0) int losses,
    @Default(0) int disconnects,
    int? averageOpponentRating,
  }) = _ProfileResultsModel;

  factory ProfileResultsModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileResultsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ProfileExtremesModel with _$ProfileExtremesModel {
  const factory ProfileExtremesModel({
    int? highestRating,
    int? highestRatingAt,
    int? lowestRating,
    int? lowestRatingAt,
    @Default(0) int bestWinStreak,
    @Default(0) int currentWinStreak,
    @Default(0) int bestLossStreak,
    @Default(0) int currentLossStreak,
    @Default(0) int bestGamesInARow,
    @Default(0) int currentGamesInARow,
    int? longestSessionMs,
    int? averageSessionMs,
  }) = _ProfileExtremesModel;

  factory ProfileExtremesModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileExtremesModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ProfileStatGameModel with _$ProfileStatGameModel {
  const factory ProfileStatGameModel({
    required String gameId,
    String? opponentNickname,
    @Default(0) int ratingDelta,
    @Default(0) int playedAt,
  }) = _ProfileStatGameModel;

  factory ProfileStatGameModel.fromJson(Map<String, dynamic> json) =>
      _$ProfileStatGameModelFromJson(json);
}
