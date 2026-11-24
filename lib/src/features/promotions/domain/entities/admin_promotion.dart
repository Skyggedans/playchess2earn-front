import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';

part 'admin_promotion.freezed.dart';

/// Who may draw: a structured rule, never a script (EG-815).
@Freezed(fromJson: false, toJson: false)
abstract class PromotionEligibilityRule with _$PromotionEligibilityRule {
  const factory PromotionEligibilityRule({
    required int minGames,
    @Default(PromotionGameKind.any) PromotionGameKind gameKind,

    /// Full moves: a round counts from `2 × minMoves` half-moves.
    @Default(0) int minMoves,
    @Default(0) int minDistinctOpponents,
    @Default(true) bool isServiceOpponentsExcluded,
    @Default(true) bool isLinkedOpponentsExcluded,
  }) = _PromotionEligibilityRule;
}

/// How many pawns an eligible player gets.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionAttemptsRule with _$PromotionAttemptsRule {
  const factory PromotionAttemptsRule({
    required int pawnsOnEligibility,
    @Default(0) int extraPawns,

    /// 0 = no extra pawns.
    @Default(0) int extraEveryGames,
    int? dailyCap,
    int? campaignCap,
  }) = _PromotionAttemptsRule;
}

/// One line of a campaign's prize table as an admin writes it.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionTierPrize with _$PromotionTierPrize {
  const factory PromotionTierPrize({
    required PrizeTier tier,

    /// [PrizeKind.cash] or [PrizeKind.trophy]; credits are only a fallback.
    required PrizeKind kind,
    double? amountUsd,
    int? issueCap,

    /// Credits paid once the cap or the budget is spent; null = a trophy.
    int? fallbackCredits,
  }) = _PromotionTierPrize;
}

/// One step's odds in basis points of 10 000.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionStepBps with _$PromotionStepBps {
  const factory PromotionStepBps({
    required int captureBps,
    @Default(0) int giftBps,
  }) = _PromotionStepBps;
}

/// The Pawn Promotion draw: six steps, rank 2→3 first, and the piece weights.
@Freezed(fromJson: false, toJson: false)
abstract class PawnPromotionConfig with _$PawnPromotionConfig {
  const factory PawnPromotionConfig({
    required List<PromotionStepBps> steps,
    required Map<PrizeTier, int> promotionWeights,
  }) = _PawnPromotionConfig;
}

/// What an admin writes a campaign with (`POST`/`PUT /admin/promotions`).
@Freezed(fromJson: false, toJson: false)
abstract class PromotionCampaignDraft with _$PromotionCampaignDraft {
  const factory PromotionCampaignDraft({
    required String name,
    @Default('') String description,
    String? artUrl,
    required DateTime startsAt,
    required DateTime endsAt,
    required PromotionEligibilityRule eligibility,
    required PromotionAttemptsRule attempts,
    required List<PromotionTierPrize> prizes,
    required PawnPromotionConfig pawnPromotion,
    @Default(0) double budgetUsd,
    @Default(0) int wageringMultiplier,
    @Default(30) int bonusExpiryDays,
    @Default(<String>[]) List<String> allowedCountries,
    @Default(<String>[]) List<String> blockedCountries,
  }) = _PromotionCampaignDraft;
}

/// A campaign as the admin page reads it: every rule block and the odds.
@Freezed(fromJson: false, toJson: false)
abstract class AdminPromotionCampaign with _$AdminPromotionCampaign {
  const factory AdminPromotionCampaign({
    required int id,
    required String name,
    required String description,
    String? artUrl,
    required PromotionCampaignStatus status,
    required DateTime startsAt,
    required DateTime endsAt,
    required PromotionEligibilityRule eligibility,
    required PromotionAttemptsRule attempts,
    required List<PromotionTierPrize> prizes,
    required PawnPromotionConfig pawnPromotion,
    required double budgetUsd,
    required double budgetUsedUsd,
    required int wageringMultiplier,
    required int bonusExpiryDays,
    required List<String> allowedCountries,
    required List<String> blockedCountries,
    required PromotionOdds odds,
    DateTime? activatedAt,
    DateTime? closedAt,
  }) = _AdminPromotionCampaign;

  const AdminPromotionCampaign._();

  /// The campaign as a form starts from it.
  PromotionCampaignDraft get draft => PromotionCampaignDraft(
    name: name,
    description: description,
    artUrl: artUrl,
    startsAt: startsAt,
    endsAt: endsAt,
    eligibility: eligibility,
    attempts: attempts,
    prizes: prizes,
    pawnPromotion: pawnPromotion,
    budgetUsd: budgetUsd,
    wageringMultiplier: wageringMultiplier,
    bonusExpiryDays: bonusExpiryDays,
    allowedCountries: allowedCountries,
    blockedCountries: blockedCountries,
  );
}

/// What one tier has issued so far.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionTierStats with _$PromotionTierStats {
  const factory PromotionTierStats({
    required PrizeTier tier,
    PrizeKind? configuredKind,
    int? issueCap,
    required int issuedCash,
    required int issuedTrophy,
    required int issuedCredits,
    required int fallbacks,
    required double paidUsd,
    required int creditsGranted,
  }) = _PromotionTierStats;
}

/// `GET /admin/promotions/{id}/stats`.
@Freezed(fromJson: false, toJson: false)
abstract class PromotionStats with _$PromotionStats {
  const factory PromotionStats({
    required int campaignId,
    required PromotionCampaignStatus status,
    required double budgetUsd,
    required double budgetUsedUsd,
    required double budgetLeftUsd,
    required int participants,
    required int attemptsStarted,
    required int attemptsInProgress,
    required int attemptsCaptured,
    required int attemptsPromoted,
    required List<PromotionTierStats> tiers,
  }) = _PromotionStats;
}

/// Why the server refused an admin write. [message] is the server's own words
/// — its 400s name the rule that failed.
class PromotionAdminException implements Exception {
  const PromotionAdminException({required this.statusCode, this.message});

  final int? statusCode;
  final String? message;

  @override
  String toString() => 'PromotionAdminException($statusCode, $message)';
}
