import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/event_class_model.dart';
import 'package:playchess2earn/src/features/shared/data/mappers/event_class_converter.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/data/mappers/sponsor_enum_converters.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

import 'sponsor_mapper.auto_mappr.dart';

/// Wire shapes to entities.
///
/// Timestamps cross as epoch milliseconds, so each one needs a custom field —
/// the same shape `ResponsibleMapper` uses. The `verified` / `featured` /
/// `selfServe` / `live` booleans are renamed on the way in, because a bare
/// adjective on the wire reads as a predicate in Dart only once it is prefixed.
@AutoMappr([
  MapType<SponsorCompanyModel, SponsorCompany>(
    fields: [Field('isVerified', from: 'verified')],
  ),
  MapType<SponsorPerkModel, SponsorPerk>(
    fields: [Field('validUntil', custom: SponsorMapper.validUntil)],
  ),
  MapType<SponsorStatsModel, SponsorStats>(),
  MapType<SponsorEventModel, SponsorEvent>(
    fields: [
      Field('startsAt', custom: SponsorMapper.startsAt),
      Field('endsAt', custom: SponsorMapper.endsAt),
    ],
  ),
  MapType<SponsorPersonModel, SponsorPerson>(),
  MapType<SponsorProfileModel, SponsorProfile>(
    fields: [
      Field('isVerified', from: 'verified'),
      Field('sponsorSince', custom: SponsorMapper.sponsorSince),
    ],
  ),
  MapType<SponsorListingModel, SponsorListing>(),
  MapType<SponsorPackageModel, SponsorPackage>(
    fields: [
      Field('isFeatured', from: 'featured'),
      Field('isSelfServe', from: 'selfServe'),
    ],
  ),
  MapType<SponsorPlacementModel, SponsorPlacement>(
    fields: [Field('isLive', from: 'live')],
  ),
  MapType<MissionPayoutSummaryModel, MissionPayoutSummary>(
    fields: [Field('isClosed', from: 'closed')],
  ),
  MapType<BrandSummaryModel, BrandSummary>(),
  MapType<BrandMemberModel, BrandMember>(
    fields: [Field('acceptedAt', custom: SponsorMapper.acceptedAt)],
  ),
  MapType<SponsorPendingBrandModel, SponsorPendingBrand>(
    fields: [Field('submittedAt', custom: SponsorMapper.submittedAt)],
  ),
  MapType<BrandModel, Brand>(
    fields: [
      Field('perkValidUntil', custom: SponsorMapper.perkValidUntil),
      Field('verifiedAt', custom: SponsorMapper.verifiedAt),
      Field('sponsorSince', custom: SponsorMapper.brandSponsorSince),
    ],
  ),
  MapType<BrandBudgetModel, BrandBudget>(
    fields: [Field('isMoneyEnabled', from: 'moneyEnabled')],
  ),
  MapType<BrandDashboardModel, BrandDashboard>(),
  MapType<SponsorStatementRowModel, SponsorStatementRow>(
    fields: [
      Field('at', custom: SponsorMapper.statementAt),
      Field('isMixed', from: 'mixed'),
    ],
  ),
  MapType<SponsorStatementPageModel, SponsorStatementPage>(),
  MapType<SponsorMissionModel, SponsorMission>(),
  MapType<SponsorMissionTemplateModel, MissionTemplateOption>(
    fields: [
      Field('isEventScoped', from: 'eventScoped'),
      Field('isThresholdSettable', from: 'thresholdSettable'),
      Field('isAvailable', from: 'available'),
    ],
  ),
  MapType<MissionClaimModel, MissionClaim>(
    fields: [Field('isExhausted', from: 'exhausted')],
  ),
  MapType<MissionPushModel, MissionPush>(
    fields: [
      Field('isExhausted', from: 'exhausted'),
      Field('isEnded', from: 'ended'),
    ],
  ),
  MapType<SponsorQuizQuestionModel, SponsorQuizQuestion>(),
  MapType<SponsorQuizModel, SponsorQuiz>(
    fields: [Field('isEditable', from: 'editable')],
  ),
  MapType<QuizAttemptModel, QuizAttempt>(),
  MapType<QuizResultModel, QuizResult>(),
  MapType<ConsentOfferModel, ConsentOffer>(
    fields: [Field('isGranted', from: 'granted')],
  ),
  MapType<MediaConsentOfferModel, MediaConsentOffer>(
    fields: [
      Field('isGranted', from: 'granted'),
      Field('purpose', custom: SponsorMapper.offerPurpose),
      Field('grantedAt', custom: SponsorMapper.offerGrantedAt),
    ],
  ),
  MapType<SponsorConsentModel, SponsorConsent>(
    fields: [
      Field('grantedAt', custom: SponsorMapper.consentGrantedAt),
      Field('withdrawnAt', custom: SponsorMapper.consentWithdrawnAt),
    ],
  ),
  MapType<SponsorCampaignEventModel, SponsorCampaignEvent>(
    fields: [Field('isSettled', from: 'settled')],
  ),
  MapType<SponsorAvailableEventModel, SponsorAvailableEvent>(
    fields: [Field('blockedReason', custom: SponsorMapper.blockedReason)],
  ),
  MapType<CampaignCheckModel, CampaignCheck>(
    fields: [
      Field('status', custom: SponsorMapper.checkStatus),
      Field('code', custom: SponsorMapper.checkCode),
    ],
  ),
  MapType<SponsorCampaignModel, SponsorCampaign>(
    fields: [
      Field('fundedAt', custom: SponsorMapper.campaignFundedAt),
      Field('settledAt', custom: SponsorMapper.campaignSettledAt),
      Field('endsAt', custom: SponsorMapper.campaignEndsAt),
      Field('launchBlockers', custom: SponsorMapper.launchBlockers),
      Field('closeBlockers', custom: SponsorMapper.closeBlockers),
    ],
  ),
], converters: _sponsorConverters)
class SponsorMapper extends $SponsorMapper {
  const SponsorMapper();

  static DateTime statementAt(SponsorStatementRowModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.at);

  static DateTime startsAt(SponsorEventModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.startsAt);

  static DateTime? endsAt(SponsorEventModel model) => _at(model.endsAt);

  static DateTime? sponsorSince(SponsorProfileModel model) =>
      _at(model.sponsorSince);

  static DateTime? validUntil(SponsorPerkModel model) => _at(model.validUntil);

  static DateTime? acceptedAt(BrandMemberModel model) => _at(model.acceptedAt);

  static DateTime? perkValidUntil(BrandModel model) =>
      _at(model.perkValidUntil);

  static DateTime? submittedAt(SponsorPendingBrandModel model) =>
      _at(model.submittedAt);

  static DateTime? verifiedAt(BrandModel model) => _at(model.verifiedAt);

  static DateTime? brandSponsorSince(BrandModel model) =>
      _at(model.sponsorSince);

  static SponsorEventBlockedReason? blockedReason(
    SponsorAvailableEventModel model,
  ) => blockedReasonFromName(model.blockedReason);

  static List<CampaignBlocker> launchBlockers(SponsorCampaignModel model) =>
      model.launchBlockers.map(blockerFromName).toList();

  static List<CampaignBlocker> closeBlockers(SponsorCampaignModel model) =>
      model.closeBlockers.map(blockerFromName).toList();

  static DateTime? campaignFundedAt(SponsorCampaignModel model) =>
      _at(model.fundedAt);

  static DateTime? campaignSettledAt(SponsorCampaignModel model) =>
      _at(model.settledAt);

  static DateTime? campaignEndsAt(SponsorCampaignModel model) =>
      _at(model.endsAt);

  static CampaignCheckStatus checkStatus(CampaignCheckModel model) =>
      CampaignCheckStatus.fromWire(model.status);

  static CampaignCheckCode checkCode(CampaignCheckModel model) =>
      CampaignCheckCode.fromWire(model.code);

  static SponsorConsentPurpose offerPurpose(MediaConsentOfferModel model) =>
      SponsorConsentPurpose.fromWire(model.purpose);

  static DateTime? offerGrantedAt(MediaConsentOfferModel model) =>
      _at(model.grantedAt);

  static DateTime? consentGrantedAt(SponsorConsentModel model) =>
      _at(model.grantedAt);

  static DateTime? consentWithdrawnAt(SponsorConsentModel model) =>
      _at(model.withdrawnAt);

  static DateTime? _at(int? epochMs) =>
      epochMs == null ? null : DateTime.fromMillisecondsSinceEpoch(epochMs);
}

const _sponsorConverters = [
  ...coreConverters,
  TypeConverter<EventClassModel, EventClass>(decodeEventClass),
  TypeConverter<SponsorModelSpeed, GameSpeedClass>(speedFromModel),
  TypeConverter<SponsorModelStatus, SponsorStatus>(statusFromModel),
  TypeConverter<SponsorModelRole, SponsorRole>(roleFromModel),
  TypeConverter<SponsorModelCampaignStatus, SponsorCampaignStatus>(
    campaignStatusFromModel,
  ),
  TypeConverter<SponsorModelEventStatus, SponsorEventStatus>(
    eventStatusFromModel,
  ),
  TypeConverter<SponsorModelMissionTemplate, MissionTemplateKind>(
    missionTemplateFromModel,
  ),
  TypeConverter<SponsorModelMissionStatus, MissionStatus>(
    missionStatusFromModel,
  ),
  TypeConverter<SponsorModelClaimState, MissionClaimState>(claimStateFromModel),
  TypeConverter<SponsorModelMissionPushKind, MissionPushKind>(
    pushKindFromModel,
  ),
  TypeConverter<SponsorModelQuizStatus, SponsorQuizStatus>(quizStatusFromModel),
  TypeConverter<SponsorModelStatementKind, SponsorStatementKind>(
    statementKindFromModel,
  ),
  TypeConverter<SponsorModelRewardType, MissionRewardKind>(rewardKindFromModel),
  TypeConverter<SponsorModelCategoryPolicy, SponsorCategoryPolicy>(
    categoryPolicyFromModel,
  ),
];

/// The public entry points. Nothing outside this file builds a mapper.
SponsorProfile sponsorProfileModelToEntity(SponsorProfileModel source) =>
    const SponsorMapper().convert<SponsorProfileModel, SponsorProfile>(source);

SponsorListing sponsorListingModelToEntity(SponsorListingModel source) =>
    const SponsorMapper().convert<SponsorListingModel, SponsorListing>(source);

SponsorPackage sponsorPackageModelToEntity(SponsorPackageModel source) =>
    const SponsorMapper().convert<SponsorPackageModel, SponsorPackage>(source);

SponsorPlacement sponsorPlacementModelToEntity(SponsorPlacementModel source) =>
    const SponsorMapper().convert<SponsorPlacementModel, SponsorPlacement>(
      source,
    );

MissionPayoutSummary missionPayoutSummaryModelToEntity(
  MissionPayoutSummaryModel source,
) => const SponsorMapper()
    .convert<MissionPayoutSummaryModel, MissionPayoutSummary>(source);

BrandSummary brandSummaryModelToEntity(BrandSummaryModel source) =>
    const SponsorMapper().convert<BrandSummaryModel, BrandSummary>(source);

Brand brandModelToEntity(BrandModel source) =>
    const SponsorMapper().convert<BrandModel, Brand>(source);

SponsorStatementPage sponsorStatementPageModelToEntity(
  SponsorStatementPageModel source,
) => const SponsorMapper()
    .convert<SponsorStatementPageModel, SponsorStatementPage>(source);

BrandBudget brandBudgetModelToEntity(BrandBudgetModel source) =>
    const SponsorMapper().convert<BrandBudgetModel, BrandBudget>(source);

BrandDashboard brandDashboardModelToEntity(BrandDashboardModel source) =>
    const SponsorMapper().convert<BrandDashboardModel, BrandDashboard>(source);

SponsorCampaign sponsorCampaignModelToEntity(SponsorCampaignModel source) =>
    const SponsorMapper().convert<SponsorCampaignModel, SponsorCampaign>(
      source,
    );

SponsorAvailableEvent sponsorAvailableEventModelToEntity(
  SponsorAvailableEventModel source,
) => const SponsorMapper()
    .convert<SponsorAvailableEventModel, SponsorAvailableEvent>(source);

SponsorPendingBrand sponsorPendingBrandModelToEntity(
  SponsorPendingBrandModel source,
) => const SponsorMapper()
    .convert<SponsorPendingBrandModel, SponsorPendingBrand>(source);

SponsorMission sponsorMissionModelToEntity(SponsorMissionModel source) =>
    const SponsorMapper().convert<SponsorMissionModel, SponsorMission>(source);

MissionTemplateOption missionTemplateModelToEntity(
  SponsorMissionTemplateModel source,
) => const SponsorMapper()
    .convert<SponsorMissionTemplateModel, MissionTemplateOption>(source);

MissionClaim missionClaimModelToEntity(MissionClaimModel source) =>
    const SponsorMapper().convert<MissionClaimModel, MissionClaim>(source);

MissionPush missionPushModelToEntity(MissionPushModel source) =>
    const SponsorMapper().convert<MissionPushModel, MissionPush>(source);

SponsorQuiz sponsorQuizModelToEntity(SponsorQuizModel source) =>
    const SponsorMapper().convert<SponsorQuizModel, SponsorQuiz>(source);

QuizAttempt quizAttemptModelToEntity(QuizAttemptModel source) =>
    const SponsorMapper().convert<QuizAttemptModel, QuizAttempt>(source);

QuizResult quizResultModelToEntity(QuizResultModel source) =>
    const SponsorMapper().convert<QuizResultModel, QuizResult>(source);

ConsentOffer consentOfferModelToEntity(ConsentOfferModel source) =>
    const SponsorMapper().convert<ConsentOfferModel, ConsentOffer>(source);

MediaConsentOffer mediaConsentOfferModelToEntity(
  MediaConsentOfferModel source,
) => const SponsorMapper().convert<MediaConsentOfferModel, MediaConsentOffer>(
  source,
);

SponsorConsent sponsorConsentModelToEntity(SponsorConsentModel source) =>
    const SponsorMapper().convert<SponsorConsentModel, SponsorConsent>(source);
