// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'tribunal.freezed.dart';
part 'tribunal.g.dart';

/// Case category — mirrors the backend `TribunalCaseType`.
enum TribunalCaseModelType {
  CHAT_ABUSE,
  SANDBAGGING,
  WIN_TRADING,
  MULTI_ACCOUNTING,
  ENGINE_ASSISTANCE,
}

/// The panel's decision — mirrors the backend `Verdict`.
enum TribunalResolvedCaseModelVerdict { GUILTY, NOT_GUILTY }

/// A reviewer's sealed vote — mirrors the backend `VoteChoice`.
enum TribunalModelVoteChoice { GUILTY, NOT_GUILTY, ABSTAIN }

/// Where a case stands — mirrors the backend `CaseStatus`.
enum TribunalCaseModelStatus { OPEN, RESOLVED, ESCALATED }

/// Why the appeal window is shut — mirrors the backend `AppealBlockReason`.
/// Only ever present when `canAppeal` is false.
enum AppealBlockReasonModel {
  NOT_THE_ACCUSED,
  NOT_RESOLVED,
  NOT_GUILTY_VERDICT,
  WINDOW_CLOSED,
  ALREADY_APPEALED,
  IS_AN_APPEAL,
}

/// Wire model for an open case — mirrors the backend `TribunalCaseDto`.
/// `closesAt` is epoch ms; the accused is masked; only sealed-vote counts.
@Freezed(copyWith: false, equal: false)
abstract class TribunalCaseModel with _$TribunalCaseModel {
  const factory TribunalCaseModel({
    required int id,
    required TribunalCaseModelType type,
    required String title,
    double? stake,
    required String accusedMasked,
    String? evidence,
    required int votesIn,
    required int votesNeeded,
    required int closesAt,
    required bool canReview,
    required bool hasVoted,
    int? appealOfCaseId,
    String? statement,
  }) = _TribunalCaseModel;

  factory TribunalCaseModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalCaseModelFromJson(json);
}

/// Wire model for one reviewer in a resolved case's panel.
@Freezed(copyWith: false, equal: false)
abstract class TribunalPanelistModel with _$TribunalPanelistModel {
  const factory TribunalPanelistModel({
    required String nickname,
    int? accuracyPct,
    required TribunalModelVoteChoice vote,
    required String rationale,
  }) = _TribunalPanelistModel;

  factory TribunalPanelistModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalPanelistModelFromJson(json);
}

/// Wire model for one page of the archive — mirrors `TribunalArchivePageDto`.
///
/// `toJson: false`: nothing ever sends a page back, and the case model it
/// holds is read-only for the same reason.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class TribunalArchivePageModel with _$TribunalArchivePageModel {
  const factory TribunalArchivePageModel({
    @Default(<TribunalResolvedCaseModel>[])
    List<TribunalResolvedCaseModel> items,
    @Default(false) bool hasMore,
    String? nextCursor,
  }) = _TribunalArchivePageModel;

  factory TribunalArchivePageModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalArchivePageModelFromJson(json);
}

/// Wire model for a resolved case in the archive — `resolvedAt` is epoch ms.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class TribunalResolvedCaseModel with _$TribunalResolvedCaseModel {
  const factory TribunalResolvedCaseModel({
    required int id,
    required TribunalCaseModelType type,
    required String title,
    required String accused,
    required int resolvedAt,
    required TribunalResolvedCaseModelVerdict verdict,
    required String penaltySummary,
    String? evidence,
    String? gameId,
    required int agree,
    required int total,
    required List<TribunalPanelistModel> panel,
    int? appealOfCaseId,
    int? overturnedAt,
    int? overturnedByCaseId,
    @Default(false) bool timedOut,
    TribunalCaseGameModel? game,
  }) = _TribunalResolvedCaseModel;

  factory TribunalResolvedCaseModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalResolvedCaseModelFromJson(json);
}

/// Wire model for the game a case is about — mirrors `TribunalCaseGameDto`.
/// The opponent is whoever is not the accused; `playedAt` is epoch ms and the
/// time control is in milliseconds, as in the profile's game history.
@Freezed(copyWith: false, equal: false)
abstract class TribunalCaseGameModel with _$TribunalCaseGameModel {
  const factory TribunalCaseGameModel({
    required String gameId,
    required int roundNumber,
    required String opponentNickname,
    required int timeBase,
    required int timeIncrement,
    required double stake,
    required int playedAt,
  }) = _TribunalCaseGameModel;

  factory TribunalCaseGameModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalCaseGameModelFromJson(json);
}

/// Wire model for the become-a-moderator checklist — mirrors `EligibilityDto`.
@Freezed(copyWith: false, equal: false)
abstract class EligibilityModel with _$EligibilityModel {
  const factory EligibilityModel({
    required int reputationHave,
    required int reputationNeed,
    required int gamesHave,
    required int gamesNeed,
    required int accountAgeMonthsHave,
    required int accountAgeMonthsNeed,
    @Default(false) bool calibrationPassed,
    int? calibrationScore,
    @Default(0) int calibrationPassMark,
    @Default(0) int calibrationQuestions,
    @Default(0) double bondHeldUsd,
    @Default(0) double bondRequiredUsd,

    /// The three earned axes alone. Defaults to [meetsAll] for a server that
    /// predates the split — the client's call to action is enabled on this, and
    /// defaulting it to false would deadlock the whole path against an older
    /// backend.
    bool? meetsBaseline,
    required bool meetsAll,
  }) = _EligibilityModel;

  factory EligibilityModel.fromJson(Map<String, dynamic> json) =>
      _$EligibilityModelFromJson(json);
}

/// Wire model for the current user's moderator status.
@Freezed(copyWith: false, equal: false)
abstract class TribunalModeratorStatusModel
    with _$TribunalModeratorStatusModel {
  const factory TribunalModeratorStatusModel({
    required bool isModerator,
    int? accuracyPct,
    int? reviewedCount,
    double? earningsThisMonthUsd,
    required EligibilityModel eligibility,
    ModeratorBondModel? bond,
    CalibrationStateModel? calibration,
  }) = _TribunalModeratorStatusModel;

  factory TribunalModeratorStatusModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalModeratorStatusModelFromJson(json);
}

/// Mirrors the backend `ModeratorBondState`.
enum ModeratorBondModelState { HELD, RETURNED, SLASHED }

/// Wire model for the good-faith bond — mirrors `ModeratorBondDto`.
///
/// [requiredUsd] and [returnAccuracyPct] ride along so the published copy can
/// interpolate them rather than restate them.
@Freezed(copyWith: false, equal: false)
abstract class ModeratorBondModel with _$ModeratorBondModel {
  const factory ModeratorBondModel({
    required double requiredUsd,
    required double heldUsd,
    ModeratorBondModelState? state,
    int? postedAt,
    int? settledAt,
    required int returnAccuracyPct,
  }) = _ModeratorBondModel;

  factory ModeratorBondModel.fromJson(Map<String, dynamic> json) =>
      _$ModeratorBondModelFromJson(json);
}

/// Wire model for where a candidate stands on the calibration test.
@Freezed(copyWith: false, equal: false)
abstract class CalibrationStateModel with _$CalibrationStateModel {
  const factory CalibrationStateModel({
    required int attempt,
    required int questionsAsked,
    required int passMark,
    int? score,
    required bool passed,
    int? submittedAt,
    int? retakeAvailableAt,
    int? liveSessionId,
    int? liveExpiresAt,
  }) = _CalibrationStateModel;

  factory CalibrationStateModel.fromJson(Map<String, dynamic> json) =>
      _$CalibrationStateModelFromJson(json);
}

/// Wire model for one question: the public face of a decided case, and
/// deliberately nothing more — a candidate who could read the verdict is not
/// being tested.
@Freezed(copyWith: false, equal: false)
abstract class CalibrationQuestionModel with _$CalibrationQuestionModel {
  const factory CalibrationQuestionModel({
    required int position,
    required int caseId,
    required TribunalCaseModelType type,
    required String title,
    String? evidence,
    double? stake,
  }) = _CalibrationQuestionModel;

  factory CalibrationQuestionModel.fromJson(Map<String, dynamic> json) =>
      _$CalibrationQuestionModelFromJson(json);
}

/// Wire model for a sitting, handed out at start and again on resume.
@Freezed(copyWith: false, equal: false)
abstract class CalibrationSessionModel with _$CalibrationSessionModel {
  const factory CalibrationSessionModel({
    required int sessionId,
    required int expiresAt,
    required int passMark,
    required List<CalibrationQuestionModel> questions,
  }) = _CalibrationSessionModel;

  factory CalibrationSessionModel.fromJson(Map<String, dynamic> json) =>
      _$CalibrationSessionModelFromJson(json);
}

/// Wire model for how a sitting came out.
@Freezed(copyWith: false, equal: false)
abstract class CalibrationResultModel with _$CalibrationResultModel {
  const factory CalibrationResultModel({
    required int sessionId,
    required int score,
    required int questionsAsked,
    required int passMark,
    required bool passed,
    int? retakeAvailableAt,
  }) = _CalibrationResultModel;

  factory CalibrationResultModel.fromJson(Map<String, dynamic> json) =>
      _$CalibrationResultModelFromJson(json);
}

/// Request body for one answer in the submitted paper.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class CalibrationAnswerRequestModel
    with _$CalibrationAnswerRequestModel {
  const factory CalibrationAnswerRequestModel({
    required int position,
    required TribunalModelVoteChoice choice,
  }) = _CalibrationAnswerRequestModel;
}

/// Request body for submitting a sitting.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class SubmitCalibrationRequestModel
    with _$SubmitCalibrationRequestModel {
  const factory SubmitCalibrationRequestModel({
    required List<CalibrationAnswerRequestModel> answers,
  }) = _SubmitCalibrationRequestModel;
}

/// Wire model for the appeal window on one case — mirrors `AppealStateDto`.
///
/// One payload drives all three appeal states, because there is exactly one
/// appeal object per case: `canAppeal` opens the form, an `appealStatus` of
/// `OPEN` means a fresh panel is voting, and `RESOLVED` carries the outcome.
/// Every timestamp is epoch ms.
@Freezed(copyWith: false, equal: false)
abstract class AppealStateModel with _$AppealStateModel {
  const factory AppealStateModel({
    required int originalCaseId,
    required bool canAppeal,
    AppealBlockReasonModel? blockedBy,
    int? appealDeadline,
    required int minStatementChars,
    int? appealCaseId,
    TribunalCaseModelStatus? appealStatus,
    int? appealFiledAt,
    int? appealVotesIn,
    int? appealVotesNeeded,
    int? appealClosesAt,
    TribunalResolvedCaseModelVerdict? appealOutcome,
    int? overturnedAt,

    /// The accused's own statement — this endpoint answers only the accused.
    String? statement,

    /// A BigDecimal: what the verdict took from the accused, or absent when it
    /// took nothing.
    double? clawedBackAmount,
    int? clawbackReturnedAt,
  }) = _AppealStateModel;

  factory AppealStateModel.fromJson(Map<String, dynamic> json) =>
      _$AppealStateModelFromJson(json);
}

/// POST body for filing an appeal — mirrors the backend `AppealRequest`.
/// Text only: the appeal carries no attachments.
@Freezed(copyWith: false, equal: false)
abstract class AppealRequestModel with _$AppealRequestModel {
  const factory AppealRequestModel({required String statement}) =
      _AppealRequestModel;

  factory AppealRequestModel.fromJson(Map<String, dynamic> json) =>
      _$AppealRequestModelFromJson(json);
}

/// POST body for sealing a vote — mirrors the backend `CastVoteRequest`.
@Freezed(copyWith: false, equal: false)
abstract class CastVoteRequestModel with _$CastVoteRequestModel {
  const factory CastVoteRequestModel({
    required TribunalModelVoteChoice choice,
    required String rationale,
  }) = _CastVoteRequestModel;

  factory CastVoteRequestModel.fromJson(Map<String, dynamic> json) =>
      _$CastVoteRequestModelFromJson(json);
}
