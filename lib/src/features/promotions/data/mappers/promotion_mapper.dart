import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/promotions/data/mappers/promotion_enum_converters.dart';
import 'package:playchess2earn/src/features/promotions/data/models/admin_promotion_models.dart';
import 'package:playchess2earn/src/features/promotions/data/models/promotion_models.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';

import 'promotion_mapper.auto_mappr.dart';

/// Wire shapes to entities and back (EG-815). Enum words and epoch
/// milliseconds cross through the converters, so no field needs a hand-written
/// conversion.
@AutoMappr(
  [
    MapType<PromotionProgressModel, PromotionProgress>(),
    MapType<PromotionSummaryModel, PromotionSummary>(),
    MapType<PromotionPrizeLineModel, PromotionPrizeLine>(),
    MapType<PromotionWinnerModel, PromotionWinner>(),
    MapType<PromotionStepOddsModel, PromotionStepOdds>(),
    MapType<PromotionTierOddsModel, PromotionTierOdds>(),
    MapType<PromotionOddsModel, PromotionOdds>(),
    MapType<PromotionDetailModel, PromotionDetail>(),
    MapType<PromotionStepModel, PromotionStep>(),
    MapType<PromotionPrizeModel, PromotionPrize>(),
    MapType<PromotionAttemptModel, PromotionAttempt>(),
    MapType<PromotionStepResultModel, PromotionStepResult>(),
    MapType<EligibilityRuleModel, PromotionEligibilityRule>(),
    MapType<PromotionEligibilityRule, EligibilityRuleModel>(),
    MapType<AttemptsRuleModel, PromotionAttemptsRule>(),
    MapType<PromotionAttemptsRule, AttemptsRuleModel>(),
    MapType<TierPrizeModel, PromotionTierPrize>(),
    MapType<PromotionTierPrize, TierPrizeModel>(),
    MapType<StepBpsModel, PromotionStepBps>(),
    MapType<PromotionStepBps, StepBpsModel>(),
    MapType<PawnPromotionConfigModel, PawnPromotionConfig>(),
    MapType<PawnPromotionConfig, PawnPromotionConfigModel>(),
    MapType<AdminPromotionCampaignModel, AdminPromotionCampaign>(),
    MapType<PromotionCampaignDraft, PromotionCampaignRequestModel>(),
    MapType<PromotionTierStatsModel, PromotionTierStats>(),
    MapType<PromotionStatsModel, PromotionStats>(),
  ],
  converters: [
    TypeConverter<String, PrizeTier>(tierFromWire),
    TypeConverter<String?, PrizeTier?>(tierFromWireOrNull),
    TypeConverter<PrizeTier, String>(tierToWire),
    TypeConverter<String, PrizeKind>(kindFromWire),
    TypeConverter<String?, PrizeKind?>(kindFromWireOrNull),
    TypeConverter<PrizeKind, String>(kindToWire),
    TypeConverter<String?, PrizeFallbackReason?>(fallbackReasonFromWire),
    TypeConverter<String, PromotionCampaignStatus>(campaignStatusFromWire),
    TypeConverter<String, PromotionMechanic>(mechanicFromWire),
    TypeConverter<String, PromotionAttemptStatus>(attemptStatusFromWire),
    TypeConverter<String, PromotionStepOutcome>(stepOutcomeFromWire),
    TypeConverter<String, PromotionGameKind>(gameKindFromWire),
    TypeConverter<PromotionGameKind, String>(gameKindToWire),
    TypeConverter<Map<String, int>, Map<PromotionExclusionReason, int>>(
      exclusionsFromWire,
    ),
    TypeConverter<Map<String, int>, Map<PrizeTier, int>>(weightsFromWire),
    TypeConverter<Map<PrizeTier, int>, Map<String, int>>(weightsToWire),
    TypeConverter<int, DateTime>(epochToDateTime),
    TypeConverter<int?, DateTime?>(epochToDateTimeOrNull),
    TypeConverter<DateTime, int>(dateTimeToEpoch),
  ],
)
class PromotionMapper extends $PromotionMapper {}

final _mapper = PromotionMapper();

PromotionSummary promotionSummaryToEntity(PromotionSummaryModel source) =>
    _mapper.convert<PromotionSummaryModel, PromotionSummary>(source);

PromotionDetail promotionDetailToEntity(PromotionDetailModel source) =>
    _mapper.convert<PromotionDetailModel, PromotionDetail>(source);

PromotionAttempt promotionAttemptToEntity(PromotionAttemptModel source) =>
    _mapper.convert<PromotionAttemptModel, PromotionAttempt>(source);

PromotionStepResult promotionStepResultToEntity(
  PromotionStepResultModel source,
) => _mapper.convert<PromotionStepResultModel, PromotionStepResult>(source);

AdminPromotionCampaign adminPromotionToEntity(
  AdminPromotionCampaignModel source,
) => _mapper.convert<AdminPromotionCampaignModel, AdminPromotionCampaign>(
  source,
);

PromotionStats promotionStatsToEntity(PromotionStatsModel source) =>
    _mapper.convert<PromotionStatsModel, PromotionStats>(source);

/// The request body for [draft], its amounts rounded to whole cents and its
/// country codes trimmed and upper-cased as the back stores them.
PromotionCampaignRequestModel promotionDraftToRequest(
  PromotionCampaignDraft draft,
) => _mapper.convert<PromotionCampaignDraft, PromotionCampaignRequestModel>(
  draft.copyWith(
    name: draft.name.trim(),
    artUrl: (draft.artUrl?.trim().isEmpty ?? true)
        ? null
        : draft.artUrl!.trim(),
    budgetUsd: toCents(draft.budgetUsd),
    prizes: [
      for (final prize in draft.prizes)
        prize.copyWith(
          amountUsd: prize.kind == .cash
              ? toCentsOrNull(prize.amountUsd)
              : null,
        ),
    ],
    allowedCountries: _countries(draft.allowedCountries),
    blockedCountries: _countries(draft.blockedCountries),
  ),
);

List<String> _countries(List<String> codes) => codes
    .map((code) => code.trim().toUpperCase())
    .where((code) => code.isNotEmpty)
    .toList();
