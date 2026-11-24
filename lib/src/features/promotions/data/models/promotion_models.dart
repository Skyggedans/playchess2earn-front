// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'promotion_models.freezed.dart';
part 'promotion_models.g.dart';

/*
 * The promotions wire (EG-815). Every time is epoch milliseconds, every
 * amount a JSON number (a BigDecimal on the back), and every enum the back's
 * own upper-case word, kept as a string here so a value this build has not
 * heard of degrades in the mapper instead of failing the whole page.
 */

/// `progress` in `GET /promotions` and `/promotions/{id}`, and
/// `GET /promotions/{id}/progress`.
@Freezed(copyWith: false, equal: false)
abstract class PromotionProgressModel with _$PromotionProgressModel {
  const factory PromotionProgressModel({
    required int counted,
    @JsonKey(name: 'required') required int requiredGames,
    @Default(0) int distinctOpponents,
    @Default(0) int requiredDistinctOpponents,
    @JsonKey(name: 'eligible') required bool isEligible,
    @Default(<String, int>{}) Map<String, int> excluded,
    @Default(0) int pawnsEarned,
    @Default(0) int pawnsUsed,
    @Default(0) int pawnsAvailable,
    @Default(0) int attemptsToday,
    int? dailyCap,
    int? gamesToNextPawn,
    @Default(false) bool canStart,
    int? openAttemptId,
  }) = _PromotionProgressModel;

  factory PromotionProgressModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionProgressModelFromJson(json);
}

/// An element of `GET /promotions`.
@Freezed(copyWith: false, equal: false)
abstract class PromotionSummaryModel with _$PromotionSummaryModel {
  const factory PromotionSummaryModel({
    required int id,
    required String name,
    @Default('') String description,
    String? artUrl,
    @Default('PAWN_PROMOTION') String mechanic,
    required int startsAt,
    required int endsAt,
    PromotionProgressModel? progress,
  }) = _PromotionSummaryModel;

  factory PromotionSummaryModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionSummaryModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionPrizeLineModel with _$PromotionPrizeLineModel {
  const factory PromotionPrizeLineModel({
    required String tier,
    required String kind,
    double? amountUsd,
    int? fallbackCredits,
  }) = _PromotionPrizeLineModel;

  factory PromotionPrizeLineModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionPrizeLineModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionWinnerModel with _$PromotionWinnerModel {
  const factory PromotionWinnerModel({
    required String nickname,
    @JsonKey(name: 'masked') @Default(true) bool isMasked,
    required String tier,
    @Default(0) double amountUsd,
    int? credits,
    required int wonAt,
  }) = _PromotionWinnerModel;

  factory PromotionWinnerModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionWinnerModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionStepOddsModel with _$PromotionStepOddsModel {
  const factory PromotionStepOddsModel({
    required int fromRank,
    required double capture,
    required double gift,
    required double advance,
    required double reach,
  }) = _PromotionStepOddsModel;

  factory PromotionStepOddsModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionStepOddsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionTierOddsModel with _$PromotionTierOddsModel {
  const factory PromotionTierOddsModel({
    required String tier,
    required String kind,
    double? amountUsd,
    int? fallbackCredits,
    required double probability,
  }) = _PromotionTierOddsModel;

  factory PromotionTierOddsModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionTierOddsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionOddsModel with _$PromotionOddsModel {
  const factory PromotionOddsModel({
    @Default(<PromotionStepOddsModel>[]) List<PromotionStepOddsModel> steps,
    @Default(0) double promotion,
    @Default(<PromotionTierOddsModel>[]) List<PromotionTierOddsModel> tiers,
    @Default(0) double expectedGifts,
    @Default(0) double expectedCashUsd,
  }) = _PromotionOddsModel;

  factory PromotionOddsModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionOddsModelFromJson(json);
}

/// `GET /promotions/{id}`.
@Freezed(copyWith: false, equal: false)
abstract class PromotionDetailModel with _$PromotionDetailModel {
  const factory PromotionDetailModel({
    required int id,
    required String name,
    @Default('') String description,
    String? artUrl,
    @Default('PAWN_PROMOTION') String mechanic,
    required String status,
    required int startsAt,
    required int endsAt,
    @JsonKey(name: 'live') @Default(false) bool isLive,
    @Default(0) int wageringMultiplier,
    @Default(30) int bonusExpiryDays,
    @Default(<PromotionPrizeLineModel>[]) List<PromotionPrizeLineModel> prizes,
    required PromotionOddsModel odds,
    @Default(<PromotionWinnerModel>[]) List<PromotionWinnerModel> winners,
    PromotionProgressModel? progress,
  }) = _PromotionDetailModel;

  factory PromotionDetailModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionDetailModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionStepModel with _$PromotionStepModel {
  const factory PromotionStepModel({
    required int stepNumber,
    required int fromRank,
    required int toRank,
    required String outcome,
    @Default(0) int roll,
    String? promotedTier,
  }) = _PromotionStepModel;

  factory PromotionStepModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionStepModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionPrizeModel with _$PromotionPrizeModel {
  const factory PromotionPrizeModel({
    required String tier,
    required String kind,
    @Default(0) double amountUsd,
    int? credits,
    String? fallbackReason,
    int? bonusGrantId,
  }) = _PromotionPrizeModel;

  factory PromotionPrizeModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionPrizeModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionAttemptModel with _$PromotionAttemptModel {
  const factory PromotionAttemptModel({
    required int id,
    required int campaignId,
    required String clientAttemptId,
    required String status,
    required int rank,
    String? promotedTier,
    required int startedAt,
    int? finishedAt,
    @Default(<PromotionStepModel>[]) List<PromotionStepModel> steps,
    @Default(<PromotionPrizeModel>[]) List<PromotionPrizeModel> prizes,
  }) = _PromotionAttemptModel;

  factory PromotionAttemptModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionAttemptModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PromotionStepResultModel with _$PromotionStepResultModel {
  const factory PromotionStepResultModel({
    required PromotionStepModel step,
    @Default(<PromotionPrizeModel>[]) List<PromotionPrizeModel> prizes,
    required PromotionAttemptModel attempt,
  }) = _PromotionStepResultModel;

  factory PromotionStepResultModel.fromJson(Map<String, dynamic> json) =>
      _$PromotionStepResultModelFromJson(json);
}

/// The body of `POST /promotions/{id}/attempts`.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class StartAttemptRequestModel with _$StartAttemptRequestModel {
  @JsonSerializable(createFactory: false)
  const factory StartAttemptRequestModel({required String clientAttemptId}) =
      _StartAttemptRequestModel;
}

/// The body of `POST /promotions/{id}/attempts/{attemptId}/steps`.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class StepRequestModel with _$StepRequestModel {
  @JsonSerializable(createFactory: false)
  const factory StepRequestModel({required String clientStepId}) =
      _StepRequestModel;
}
