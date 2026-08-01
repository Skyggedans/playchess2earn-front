// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'puzzles.freezed.dart';
part 'puzzles.g.dart';

/// Mirrors the backend `PuzzleMode`.
///
/// [UNKNOWN] is client-only: the server may offer a mode this build predates,
/// and a hub that throws on decode is worse than one that hides a card.
enum PuzzleModeModel { FREE, RUSH, DUEL, RACE, TOURNAMENT, UNKNOWN }

/// Mirrors the backend `PuzzleSessionStatus`.
enum PuzzleSessionStatusModel {
  MATCHING,
  COUNTDOWN,
  RUNNING,
  FINISHED,
  SETTLED,
  CANCELED,
  ABANDONED,
  UNKNOWN,
}

/// Mirrors the backend `PuzzlePlayerOutcome`.
enum PuzzlePlayerOutcomeModel {
  PENDING,
  WON,
  LOST,
  CASHED_OUT,
  PLACED,
  FORFEITED,
  REFUNDED,
  UNKNOWN,
}

/// Mirrors the backend `PuzzleAttemptResult`.
enum PuzzleAttemptResultModel {
  PENDING,
  SOLVED,
  FAILED,
  TIMED_OUT,
  SKIPPED,
  UNKNOWN,
}

/// One puzzle as the solver sees it. Carries no solution by design.
@Freezed(copyWith: false, equal: false)
abstract class PuzzleServeModel with _$PuzzleServeModel {
  const factory PuzzleServeModel({
    required int ordinal,
    required String fen,
    required String sideToMove,
    required int rating,
    required int moveCount,
    required int ply,
    required int servedAt,
    String? theme,
  }) = _PuzzleServeModel;

  factory PuzzleServeModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleServeModelFromJson(json);
}

/// Wire model for `GET /puzzles/modes`.
@Freezed(copyWith: false, equal: false)
abstract class PuzzleModeInfoModel with _$PuzzleModeInfoModel {
  const factory PuzzleModeInfoModel({
    @JsonKey(unknownEnumValue: PuzzleModeModel.UNKNOWN)
    required PuzzleModeModel key,
    required int seats,
    required List<double> stakes,
    required int rakeBps,
    required bool available,
    int? durationSecs,
    int? targetSolves,
    int? multiplierBps,
  }) = _PuzzleModeInfoModel;

  factory PuzzleModeInfoModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleModeInfoModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzlePlayerModel with _$PuzzlePlayerModel {
  const factory PuzzlePlayerModel({
    required String nickname,
    required int score,
    required int solved,
    required int misses,
    required int combo,
    @JsonKey(unknownEnumValue: PuzzlePlayerOutcomeModel.UNKNOWN)
    required PuzzlePlayerOutcomeModel outcome,
    required double payout,
    required bool isYou,
    String? avatarUrl,
    int? place,
  }) = _PuzzlePlayerModel;

  factory PuzzlePlayerModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzlePlayerModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleSessionModel with _$PuzzleSessionModel {
  const factory PuzzleSessionModel({
    required String id,
    @JsonKey(unknownEnumValue: PuzzleModeModel.UNKNOWN)
    required PuzzleModeModel mode,
    @JsonKey(unknownEnumValue: PuzzleSessionStatusModel.UNKNOWN)
    required PuzzleSessionStatusModel status,
    required double stake,
    required double pot,
    required int seats,
    required int serverNow,
    required List<PuzzlePlayerModel> players,
    int? startsAt,
    int? targetSolves,
    int? maxMisses,
    int? deadlineAt,
    PuzzleServeModel? current,
    int? ratingDelta,
  }) = _PuzzleSessionModel;

  factory PuzzleSessionModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleSessionModelFromJson(json);
}

/// Request body for `POST /puzzles/sessions`.
@Freezed(copyWith: false, equal: false)
abstract class PuzzleSessionCreateModel with _$PuzzleSessionCreateModel {
  const factory PuzzleSessionCreateModel({
    required PuzzleModeModel mode,
    required double stake,
  }) = _PuzzleSessionCreateModel;

  factory PuzzleSessionCreateModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleSessionCreateModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleMoveRequestModel with _$PuzzleMoveRequestModel {
  const factory PuzzleMoveRequestModel({
    required int ordinal,
    required int ply,
    required String uci,
    int? clientElapsedMs,
  }) = _PuzzleMoveRequestModel;

  factory PuzzleMoveRequestModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleMoveRequestModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleMoveResultModel with _$PuzzleMoveResultModel {
  const factory PuzzleMoveResultModel({
    required bool correct,
    required bool solved,
    @JsonKey(unknownEnumValue: PuzzleAttemptResultModel.UNKNOWN)
    required PuzzleAttemptResultModel result,
    required int points,
    required int score,
    required int solvedCount,
    required int misses,
    required int combo,
    String? replyUci,
    String? fen,
    String? theme,
    PuzzleServeModel? next,
    PuzzleSessionModel? session,
  }) = _PuzzleMoveResultModel;

  factory PuzzleMoveResultModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleMoveResultModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleHintRequestModel with _$PuzzleHintRequestModel {
  const factory PuzzleHintRequestModel({required int ordinal}) =
      _PuzzleHintRequestModel;

  factory PuzzleHintRequestModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleHintRequestModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleHintResultModel with _$PuzzleHintResultModel {
  const factory PuzzleHintResultModel({
    required String fromSquare,
    required int pointsFactorBps,
  }) = _PuzzleHintResultModel;

  factory PuzzleHintResultModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleHintResultModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleStatsModel with _$PuzzleStatsModel {
  const factory PuzzleStatsModel({
    required int rating,
    required int solved,
    required int winRatePercent,
    required int dayStreak,
    required int bestStreak,
    required double netEarned,
  }) = _PuzzleStatsModel;

  factory PuzzleStatsModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleStatsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleLeaderboardRowModel with _$PuzzleLeaderboardRowModel {
  const factory PuzzleLeaderboardRowModel({
    required int rank,
    required String nickname,
    required int solved,
    required double earned,
    String? avatarUrl,
    String? title,
  }) = _PuzzleLeaderboardRowModel;

  factory PuzzleLeaderboardRowModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleLeaderboardRowModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleLeaderboardModel with _$PuzzleLeaderboardModel {
  const factory PuzzleLeaderboardModel({
    required List<PuzzleLeaderboardRowModel> top,
    PuzzleLeaderboardRowModel? you,
  }) = _PuzzleLeaderboardModel;

  factory PuzzleLeaderboardModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleLeaderboardModelFromJson(json);
}

/// One easy puzzle for the marketing page — the only wire model that carries a
/// solution, and only because nothing about it is rated, scored or paid.
@Freezed(copyWith: false, equal: false)
abstract class PuzzleDemoModel with _$PuzzleDemoModel {
  const factory PuzzleDemoModel({
    required String fen,
    required String sideToMove,
    required List<String> solutionUci,
    required int rating,
    String? theme,
  }) = _PuzzleDemoModel;

  factory PuzzleDemoModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleDemoModelFromJson(json);
}

/// One open table in the live-now strip.
@Freezed(copyWith: false, equal: false)
abstract class PuzzleOpenSeatModel with _$PuzzleOpenSeatModel {
  const factory PuzzleOpenSeatModel({
    @JsonKey(unknownEnumValue: PuzzleModeModel.UNKNOWN)
    required PuzzleModeModel mode,
    required double stake,
    required double pot,
    required int seats,
    required int seatsTaken,
    required int openTables,
  }) = _PuzzleOpenSeatModel;

  factory PuzzleOpenSeatModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleOpenSeatModelFromJson(json);
}

/// The shared scoreboard pushed over STOMP. Carries no position by design.
@Freezed(copyWith: false, equal: false)
abstract class PuzzleSessionStompModel with _$PuzzleSessionStompModel {
  const factory PuzzleSessionStompModel({
    required String id,
    @JsonKey(unknownEnumValue: PuzzleModeModel.UNKNOWN)
    required PuzzleModeModel mode,
    @JsonKey(unknownEnumValue: PuzzleSessionStatusModel.UNKNOWN)
    required PuzzleSessionStatusModel status,
    required int seats,
    required int seatsTaken,
    required int serverNow,
    required List<PuzzleStompPlayerModel> players,
    int? startsAt,
    int? deadlineAt,
  }) = _PuzzleSessionStompModel;

  factory PuzzleSessionStompModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleSessionStompModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PuzzleStompPlayerModel with _$PuzzleStompPlayerModel {
  const factory PuzzleStompPlayerModel({
    required String nickname,
    required int score,
    required int solved,
    required int misses,
    required bool isDone,
    String? avatarUrl,
  }) = _PuzzleStompPlayerModel;

  factory PuzzleStompPlayerModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleStompPlayerModelFromJson(json);
}

/// Wire model for `GET /puzzles/hub` — everything the lobby screen needs.
@Freezed(copyWith: false, equal: false)
abstract class PuzzleHubModel with _$PuzzleHubModel {
  const factory PuzzleHubModel({
    required int rating,
    required int dayStreak,
    required double earned7d,
    required bool isFreeAvailable,
    required List<PuzzleModeInfoModel> modes,
    required PuzzleStatsModel stats,
    required PuzzleLeaderboardModel leaderboard,
    @Default([]) List<PuzzleOpenSeatModel> openSeats,
    String? resumableSessionId,
  }) = _PuzzleHubModel;

  factory PuzzleHubModel.fromJson(Map<String, dynamic> json) =>
      _$PuzzleHubModelFromJson(json);
}
