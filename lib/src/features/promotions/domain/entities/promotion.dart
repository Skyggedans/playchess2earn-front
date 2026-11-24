import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';

part 'promotion.freezed.dart';

/// Where the signed-in player stands in one campaign (EG-815): the games that
/// counted, why the others did not, and the pawns they have to play.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionProgress with _$PromotionProgress {
  const factory PromotionProgress({
    required int counted,
    required int requiredGames,
    required int distinctOpponents,
    required int requiredDistinctOpponents,
    required bool isEligible,

    /// Rounds left out, by reason; reasons with none are absent.
    required Map<PromotionExclusionReason, int> excluded,
    required int pawnsEarned,
    required int pawnsUsed,
    required int pawnsAvailable,
    required int attemptsToday,

    /// Null = no daily cap.
    int? dailyCap,

    /// Counted games still to play for the next pawn; null when no more can
    /// be earned.
    int? gamesToNextPawn,

    /// Whether a start would be accepted right now, gates aside.
    required bool canStart,

    /// The attempt still on the board, if any — a start resumes it.
    int? openAttemptId,
  }) = _PromotionProgress;

  const PromotionProgress._();

  /// How far toward eligibility, 0..1.
  double get countedShare =>
      requiredGames <= 0 ? 1 : (counted / requiredGames).clamp(0, 1).toDouble();

  int get excludedTotal => excluded.values.fold(0, (sum, n) => sum + n);

  bool get isDailyCapReached => dailyCap != null && attemptsToday >= dailyCap!;
}

/// A live campaign as the list shows it.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionSummary with _$PromotionSummary {
  const factory PromotionSummary({
    required int id,
    required String name,
    required String description,
    String? artUrl,
    required PromotionMechanic mechanic,
    required DateTime startsAt,
    required DateTime endsAt,

    /// Null for a guest.
    PromotionProgress? progress,
  }) = _PromotionSummary;
}

/// One line of the prize table, as published.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionPrizeLine with _$PromotionPrizeLine {
  const factory PromotionPrizeLine({
    required PrizeTier tier,
    required PrizeKind kind,
    double? amountUsd,
    int? fallbackCredits,
  }) = _PromotionPrizeLine;
}

/// A recent promotion, for the winners feed.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionWinner with _$PromotionWinner {
  const factory PromotionWinner({
    /// Masked ("Mo***v") unless the winner chose to be named.
    required String nickname,
    required bool isMasked,
    required PrizeTier tier,
    required double amountUsd,
    int? credits,
    required DateTime wonAt,
  }) = _PromotionWinner;
}

/// One step's published odds, probabilities in 0..1.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionStepOdds with _$PromotionStepOdds {
  const factory PromotionStepOdds({
    required int fromRank,
    required double capture,
    required double gift,
    required double advance,

    /// The chance a fresh pawn gets this far at all.
    required double reach,
  }) = _PromotionStepOdds;
}

/// A piece's published odds, per attempt.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionTierOdds with _$PromotionTierOdds {
  const factory PromotionTierOdds({
    required PrizeTier tier,
    required PrizeKind kind,
    double? amountUsd,
    int? fallbackCredits,
    required double probability,
  }) = _PromotionTierOdds;
}

/// Everything a campaign publishes about its draw, computed by the server
/// from the config the draw reads.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionOdds with _$PromotionOdds {
  const factory PromotionOdds({
    required List<PromotionStepOdds> steps,
    required double promotion,
    required List<PromotionTierOdds> tiers,
    required double expectedGifts,
    required double expectedCashUsd,
  }) = _PromotionOdds;
}

/// A published campaign's page.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionDetail with _$PromotionDetail {
  const factory PromotionDetail({
    required int id,
    required String name,
    required String description,
    String? artUrl,
    required PromotionMechanic mechanic,
    required PromotionCampaignStatus status,
    required DateTime startsAt,
    required DateTime endsAt,
    required bool isLive,
    required int wageringMultiplier,
    required int bonusExpiryDays,
    required List<PromotionPrizeLine> prizes,
    required PromotionOdds odds,
    required List<PromotionWinner> winners,
    PromotionProgress? progress,
  }) = _PromotionDetail;
}

/// What one step did.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionStep with _$PromotionStep {
  const factory PromotionStep({
    required int stepNumber,
    required int fromRank,
    required int toRank,
    required PromotionStepOutcome outcome,

    /// 0..9999, the server's roll — published for audit.
    required int roll,
    PrizeTier? promotedTier,
  }) = _PromotionStep;
}

/// A prize an attempt paid.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionPrize with _$PromotionPrize {
  const factory PromotionPrize({
    required PrizeTier tier,
    required PrizeKind kind,
    required double amountUsd,
    int? credits,
    PrizeFallbackReason? fallbackReason,
    int? bonusGrantId,
  }) = _PromotionPrize;
}

/// One pawn on the board: its rank, its steps and what it paid.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionAttempt with _$PromotionAttempt {
  const factory PromotionAttempt({
    required int id,
    required int campaignId,
    required String clientAttemptId,
    required PromotionAttemptStatus status,
    required int rank,
    PrizeTier? promotedTier,
    required DateTime startedAt,
    DateTime? finishedAt,
    required List<PromotionStep> steps,
    required List<PromotionPrize> prizes,
  }) = _PromotionAttempt;
}

/// What one step did, with the attempt as it now stands.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionStepResult with _$PromotionStepResult {
  const factory PromotionStepResult({
    required PromotionStep step,
    required List<PromotionPrize> prizes,
    required PromotionAttempt attempt,
  }) = _PromotionStepResult;
}

/// Why the server would not start an attempt or take a step. Each one reads
/// as its own sentence.
enum PromotionRefusal {
  notLive,
  notEligible,
  noPawns,
  dailyCap,
  regionExcluded,
  attemptFinished,

  /// A responsible-play timeout is running.
  timeout,

  /// The player excluded themselves.
  selfExcluded,

  /// The platform's region rules refuse real-money features here.
  geoBlocked,

  /// The region allows free play only.
  geoFreePlayOnly,

  /// The account is locked.
  accountLocked,

  /// A service account, or any other 403 without a code.
  forbidden,

  /// Signed out.
  signInRequired,

  /// No such campaign or attempt.
  notFound,

  /// The network, or anything else: the same request may be retried.
  failed,
}

/// The server refused a promotion call.
class PromotionException implements Exception {
  const PromotionException(this.refusal);

  final PromotionRefusal refusal;

  @override
  String toString() => 'PromotionException(${refusal.name})';
}
