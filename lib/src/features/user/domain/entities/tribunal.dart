import 'package:freezed_annotation/freezed_annotation.dart';

part 'tribunal.freezed.dart';

/// A Tribunal case category.
enum TribunalCaseType {
  chatAbuse,
  sandbagging,
  winTrading,
  multiAccounting,
  engineAssistance,
}

/// The panel's decision on a resolved case.
enum Verdict { guilty, notGuilty }

/// A reviewer's sealed vote.
enum VoteChoice { guilty, notGuilty, abstain }

/// An open case: accused masked, blind (only sealed-vote counts), with
/// per-viewer review flags.
@Freezed(fromJson: false, toJson: false)
abstract class TribunalCase with _$TribunalCase {
  const factory TribunalCase({
    required int id,
    required TribunalCaseType type,
    required String title,
    double? stake,
    required String accusedMasked,
    String? evidence,
    required int votesIn,
    required int votesNeeded,
    required DateTime closesAt,
    required bool canReview,
    required bool hasVoted,
  }) = _TribunalCase;
}

/// One reviewer's public entry in a resolved case's panel.
@Freezed(fromJson: false, toJson: false)
abstract class TribunalPanelist with _$TribunalPanelist {
  const factory TribunalPanelist({
    required String nickname,
    int? accuracyPct,
    required VoteChoice vote,
    required String rationale,
  }) = _TribunalPanelist;
}

/// A resolved case in the public archive: accused revealed, full panel.
@Freezed(fromJson: false, toJson: false)
abstract class TribunalResolvedCase with _$TribunalResolvedCase {
  const factory TribunalResolvedCase({
    required int id,
    required TribunalCaseType type,
    required String title,
    required String accused,
    required DateTime resolvedAt,
    required Verdict verdict,
    required String penaltySummary,

    /// Verbatim, the evidence the panel reviewed. For auto-detected engine
    /// cases it reads "Average engine match N% across M recent rated games" —
    /// the only truthful source for the lockout screen's match figure.
    String? evidence,

    /// The single game the case links to, when it has one. Often null:
    /// auto-detected engine cases link no game at all.
    String? gameId,
    required int agree,
    required int total,
    required List<TribunalPanelist> panel,
  }) = _TribunalResolvedCase;
}

/// The current user's have/need standing against the moderator requirements.
@Freezed(fromJson: false, toJson: false)
abstract class TribunalEligibility with _$TribunalEligibility {
  const factory TribunalEligibility({
    required int reputationHave,
    required int reputationNeed,
    required int gamesHave,
    required int gamesNeed,
    required int accountAgeMonthsHave,
    required int accountAgeMonthsNeed,
    required bool meetsAll,
  }) = _TribunalEligibility;
}

/// The current user's moderator status + eligibility.
@Freezed(fromJson: false, toJson: false)
abstract class TribunalModeratorStatus with _$TribunalModeratorStatus {
  const factory TribunalModeratorStatus({
    required bool isModerator,
    int? accuracyPct,
    int? reviewedCount,
    required TribunalEligibility eligibility,
  }) = _TribunalModeratorStatus;
}
