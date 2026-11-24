// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/promotions/data/models/promotion_models.dart';

part 'admin_promotion_models.freezed.dart';
part 'admin_promotion_models.g.dart';

/// `eligibility` — the back's `EligibilityRule`, read and written alike.
@Freezed(copyWith: false, equal: false)
abstract class EligibilityRuleModel with _$EligibilityRuleModel {
  const factory EligibilityRuleModel({
    required int minGames,
    @Default('ANY') String gameKind,
    @Default(0) int minMoves,
    @Default(0) int minDistinctOpponents,
    @JsonKey(name: 'excludeServiceOpponents')
    @Default(true)
    bool isServiceOpponentsExcluded,
    @JsonKey(name: 'excludeLinkedOpponents')
    @Default(true)
    bool isLinkedOpponentsExcluded,
  }) = _EligibilityRuleModel;

  factory EligibilityRuleModel.fromJson(Map<String, dynamic> json) =>
      _$EligibilityRuleModelFromJson(json);
}

/// `attempts` — the back's `AttemptsRule`.
@Freezed(copyWith: false, equal: false)
abstract class AttemptsRuleModel with _$AttemptsRuleModel {
  const factory AttemptsRuleModel({
    required int pawnsOnEligibility,
    @Default(0) int extraPawns,
    @Default(0) int extraEveryGames,
    int? dailyCap,
    int? campaignCap,
  }) = _AttemptsRuleModel;

  factory AttemptsRuleModel.fromJson(Map<String, dynamic> json) =>
      _$AttemptsRuleModelFromJson(json);
}

/// One line of `prizes` — the back's `TierPrize`.
@Freezed(copyWith: false, equal: false)
abstract class TierPrizeModel with _$TierPrizeModel {
  const factory TierPrizeModel({
    required String tier,
    required String kind,
    double? amountUsd,
    int? issueCap,
    int? fallbackCredits,
  }) = _TierPrizeModel;

  factory TierPrizeModel.fromJson(Map<String, dynamic> json) =>
      _$TierPrizeModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class StepBpsModel with _$StepBpsModel {
  const factory StepBpsModel({
    required int captureBps,
    @Default(0) int giftBps,
  }) = _StepBpsModel;

  factory StepBpsModel.fromJson(Map<String, dynamic> json) =>
      _$StepBpsModelFromJson(json);
}

/// `pawnPromotion` — six steps and the piece weights, keyed by tier word.
@Freezed(copyWith: false, equal: false)
abstract class PawnPromotionConfigModel with _$PawnPromotionConfigModel {
  @JsonSerializable(explicitToJson: true)
  const factory PawnPromotionConfigModel({
    required List<StepBpsModel> steps,
    @Default(<String, int>{}) Map<String, int> promotionWeights,
  }) = _PawnPromotionConfigModel;

  factory PawnPromotionConfigModel.fromJson(Map<String, dynamic> json) =>
      _$PawnPromotionConfigModelFromJson(json);
}

/// An element of `GET /admin/promotions`.
@Freezed(copyWith: false, equal: false)
abstract class AdminPromotionCampaignModel with _$AdminPromotionCampaignModel {
  const factory AdminPromotionCampaignModel({
    required int id,
    required String name,
    @Default('') String description,
    String? artUrl,
    required String status,
    required int startsAt,
    required int endsAt,
    required EligibilityRuleModel eligibility,
    required AttemptsRuleModel attempts,
    @Default(<TierPrizeModel>[]) List<TierPrizeModel> prizes,
    required PawnPromotionConfigModel pawnPromotion,
    @Default(0) double budgetUsd,
    @Default(0) double budgetUsedUsd,
    @Default(0) int wageringMultiplier,
    @Default(30) int bonusExpiryDays,
    @Default(<String>[]) List<String> allowedCountries,
    @Default(<String>[]) List<String> blockedCountries,
    required PromotionOddsModel odds,
    int? activatedAt,
    int? closedAt,
  }) = _AdminPromotionCampaignModel;

  factory AdminPromotionCampaignModel.fromJson(Map<String, dynamic> json) =>
      _$AdminPromotionCampaignModelFromJson(json);
}

/// The body of `POST /admin/promotions` and `PUT /admin/promotions/{id}`.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class PromotionCampaignRequestModel
    with _$PromotionCampaignRequestModel {
  @JsonSerializable(createFactory: false, explicitToJson: true)
  const factory PromotionCampaignRequestModel({
    required String name,
    required String description,
    String? artUrl,
    required int startsAt,
    required int endsAt,
    @Default('PAWN_PROMOTION') String mechanic,
    required EligibilityRuleModel eligibility,
    required AttemptsRuleModel attempts,
    required List<TierPrizeModel> prizes,
    required PawnPromotionConfigModel pawnPromotion,
    required double budgetUsd,
    @Default('BONUS') String payoutType,
    required int wageringMultiplier,
    required int bonusExpiryDays,
    required List<String> allowedCountries,
    required List<String> blockedCountries,
  }) = _PromotionCampaignRequestModel;
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionTierStatsModel with _$PromotionTierStatsModel {
  const factory PromotionTierStatsModel({
    required String tier,
    String? configuredKind,
    int? issueCap,
    @Default(0) int issuedCash,
    @Default(0) int issuedTrophy,
    @Default(0) int issuedCredits,
    @Default(0) int fallbacks,
    @Default(0) double paidUsd,
    @Default(0) int creditsGranted,
  }) = _PromotionTierStatsModel;

  factory PromotionTierStatsModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionTierStatsModelFromJson(json);
}

/// `GET /admin/promotions/{id}/stats`.
@Freezed(copyWith: false, equal: false)
abstract class PromotionStatsModel with _$PromotionStatsModel {
  const factory PromotionStatsModel({
    required int campaignId,
    required String status,
    @Default(0) double budgetUsd,
    @Default(0) double budgetUsedUsd,
    @Default(0) double budgetLeftUsd,
    @Default(0) int participants,
    @Default(0) int attemptsStarted,
    @Default(0) int attemptsInProgress,
    @Default(0) int attemptsCaptured,
    @Default(0) int attemptsPromoted,
    @Default(<PromotionTierStatsModel>[]) List<PromotionTierStatsModel> tiers,
  }) = _PromotionStatsModel;

  factory PromotionStatsModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionStatsModelFromJson(json);
}
