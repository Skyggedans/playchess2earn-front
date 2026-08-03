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

/// Wire model for a resolved case in the archive — `resolvedAt` is epoch ms.
@Freezed(copyWith: false, equal: false)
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
  }) = _TribunalResolvedCaseModel;

  factory TribunalResolvedCaseModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalResolvedCaseModelFromJson(json);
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
    required EligibilityModel eligibility,
  }) = _TribunalModeratorStatusModel;

  factory TribunalModeratorStatusModel.fromJson(Map<String, dynamic> json) =>
      _$TribunalModeratorStatusModelFromJson(json);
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
