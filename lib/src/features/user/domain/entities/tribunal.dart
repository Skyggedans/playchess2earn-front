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

/// Where a case stands.
enum TribunalCaseStatus { open, resolved, escalated }

/// Why the appeal window is shut. Present only when the appeal is refused, and
/// each value is a different sentence to the player — never a generic "no".
enum AppealBlockReason {
  notTheAccused,
  notResolved,
  notGuiltyVerdict,
  windowClosed,
  alreadyAppealed,
  isAnAppeal,
}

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

    /// The case this one re-hears, when it is an appeal. The panel is deciding
    /// whether a verdict was wrong, not whether an accusation carries, and the
    /// server sends this precisely so they can be told which (EG-670).
    int? appealOfCaseId,

    /// The appellant's own evidence, on an appeal — and only for a reviewer
    /// seated on this panel: the server withholds it from everyone else on a
    /// public endpoint (EG-572). Null therefore means "not yours to read",
    /// never "the appellant wrote nothing".
    String? statement,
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

/// One page of the public verdict archive (EG-657).
///
/// [nextCursor] is the server's own token naming the last case of this page:
/// hand it back to get the next one. Null when there is nothing more to ask
/// for, which is also what [hasMore] says.
@Freezed(toJson: false, fromJson: false)
abstract class TribunalArchivePage with _$TribunalArchivePage {
  const factory TribunalArchivePage({
    required List<TribunalResolvedCase> items,
    required bool hasMore,
    String? nextCursor,
  }) = _TribunalArchivePage;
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

    /// The case this one appealed, when it is an appeal.
    int? appealOfCaseId,

    /// When a successful appeal overturned this verdict, and which appeal it
    /// was. Null for every verdict that stands.
    DateTime? overturnedAt,
    int? overturnedByCaseId,

    /// Decided because the clock ran out rather than because the panel
    /// finished. [total] counts only the reviewers who sealed a vote, so a
    /// timed-out case honestly reads "2 of 2" — and a reader cannot tell that
    /// from a panel of two unless this is shown beside it (EG-671).
    @Default(false) bool timedOut,

    /// [gameId] as a row: who the accused played, at what clock, for what.
    /// Null whenever [gameId] is.
    TribunalCaseGame? game,
  }) = _TribunalResolvedCase;
}

/// The one game a case is about, seen from the accused's side of the board.
@Freezed(fromJson: false, toJson: false)
abstract class TribunalCaseGame with _$TribunalCaseGame {
  const factory TribunalCaseGame({
    required String gameId,

    /// Which round of the game's series the case is about, 1-based.
    required int roundNumber,
    required String opponentNickname,

    /// Milliseconds, as everywhere else the client reads a time control.
    required int timeBase,
    required int timeIncrement,
    required double stake,
    required DateTime playedAt,
  }) = _TribunalCaseGame;
}

/// The appeal window on one case, and — once filed — where the appeal stands.
///
/// A single entity rather than three, because the backend keeps exactly one
/// appeal per case: the same payload answers "can I appeal?", "is my appeal
/// being read?" and "what did they decide?". Which of those it is falls out of
/// [canAppeal] and [appealStatus] rather than out of a separate fetch.
@Freezed(fromJson: false, toJson: false)
abstract class AppealState with _$AppealState {
  const factory AppealState({
    required int originalCaseId,
    required bool canAppeal,
    AppealBlockReason? blockedBy,
    DateTime? appealDeadline,

    /// The shortest statement the server will accept. Rendered, never
    /// hardcoded: it is a backend knob, and a form that demands a different
    /// number than the server enforces rejects people for no stated reason.
    required int minStatementChars,
    int? appealCaseId,
    TribunalCaseStatus? appealStatus,
    DateTime? appealFiledAt,

    /// Blind, like the original panel: counts only, never who voted which way,
    /// until every vote is in.
    int? appealVotesIn,
    int? appealVotesNeeded,
    DateTime? appealClosesAt,

    /// The fresh panel's decision. `notGuilty` means overturned; `guilty` means
    /// the original verdict stands.
    Verdict? appealOutcome,
    DateTime? overturnedAt,

    /// What the accused wrote, as the panel reads it. Only the accused gets
    /// this endpoint, so it is theirs to see back.
    String? statement,

    /// What was taken from the accused at the verdict and paid to the
    /// opponent. Null when the case took nothing.
    double? clawedBack,

    /// When the platform gave [clawedBack] back after the appeal overturned
    /// the verdict. The opponent keeps their refund either way.
    DateTime? clawbackReturnedAt,
  }) = _AppealState;

  const AppealState._();

  /// Whether an appeal has been filed at all.
  bool get hasAppeal => appealCaseId != null;

  /// A fresh panel is reading it right now.
  bool get isInReview => appealStatus == .open;

  /// The fresh panel has finished — [appealOutcome] says which way.
  bool get isDecided => appealStatus == .resolved;

  /// The appeal was upheld: the original verdict is overturned.
  bool get isUpheld => appealOutcome == .notGuilty;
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
    @Default(false) bool calibrationPassed,
    int? calibrationScore,
    @Default(0) int calibrationPassMark,
    @Default(0) int calibrationQuestions,
    @Default(0) double bondHeldUsd,
    @Default(0) double bondRequiredUsd,

    /// The three earned axes alone — what the "become a moderator" call to
    /// action is enabled on, because that button is what STARTS the other two.
    @Default(false) bool meetsBaseline,
    required bool meetsAll,
  }) = _TribunalEligibility;
}

/// What became of a moderator's bond.
enum ModeratorBondState { held, returned, slashed, unknown }

/// The good-faith bond, as the moderator rail reads it.
@Freezed(fromJson: false, toJson: false)
abstract class ModeratorBond with _$ModeratorBond {
  const factory ModeratorBond({
    required double requiredUsd,
    required double heldUsd,
    ModeratorBondState? state,
    DateTime? postedAt,
    DateTime? settledAt,

    /// The accuracy at which retiring returns it. Carried rather than restated
    /// in the copy, so config and published sentence cannot drift apart.
    required int returnAccuracyPct,
  }) = _ModeratorBond;
}

/// Where a candidate stands on the calibration test.
@Freezed(fromJson: false, toJson: false)
abstract class CalibrationState with _$CalibrationState {
  const factory CalibrationState({
    required int attempt,
    required int questionsAsked,
    required int passMark,
    int? score,
    required bool passed,
    DateTime? submittedAt,

    /// When another attempt may be started; null when there is nothing to wait
    /// for (never sat, or already passed).
    DateTime? retakeAvailableAt,

    /// The sitting still open right now, if any.
    int? liveSessionId,
    DateTime? liveExpiresAt,
  }) = _CalibrationState;
}

/// One question: the public face of a decided case, and nothing else.
@Freezed(fromJson: false, toJson: false)
abstract class CalibrationQuestion with _$CalibrationQuestion {
  const factory CalibrationQuestion({
    required int position,
    required int caseId,
    required TribunalCaseType type,
    required String title,
    String? evidence,
    double? stake,
  }) = _CalibrationQuestion;
}

/// A sitting, handed out at start and again on resume.
@Freezed(fromJson: false, toJson: false)
abstract class CalibrationSession with _$CalibrationSession {
  const factory CalibrationSession({
    required int sessionId,
    required DateTime expiresAt,
    required int passMark,
    required List<CalibrationQuestion> questions,
  }) = _CalibrationSession;
}

/// How a sitting came out.
@Freezed(fromJson: false, toJson: false)
abstract class CalibrationResult with _$CalibrationResult {
  const factory CalibrationResult({
    required int sessionId,
    required int score,
    required int questionsAsked,
    required int passMark,
    required bool passed,
    DateTime? retakeAvailableAt,
  }) = _CalibrationResult;
}

/// The current user's moderator status + eligibility.
@Freezed(fromJson: false, toJson: false)
abstract class TribunalModeratorStatus with _$TribunalModeratorStatus {
  const factory TribunalModeratorStatus({
    required bool isModerator,
    int? accuracyPct,
    int? reviewedCount,

    /// What the fine pool paid this reviewer since the first of the month, UTC
    /// (EG-667). Null for anyone who is not a moderator — their card has no
    /// earnings line, and a 0 on it would read as a moderator who earned
    /// nothing.
    double? earningsThisMonthUsd,
    required TribunalEligibility eligibility,
    ModeratorBond? bond,
    CalibrationState? calibration,
  }) = _TribunalModeratorStatus;
}
