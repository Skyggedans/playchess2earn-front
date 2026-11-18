// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/event_class_model.dart';

part 'sponsor.freezed.dart';
part 'sponsor.g.dart';

// Top-level (de)serializers required by retrofit's `parser: .FlutterCompute`.
SponsorProfileModel deserializeSponsorProfileModel(Map<String, dynamic> json) =>
    SponsorProfileModel.fromJson(json);

List<SponsorListingModel> deserializeSponsorListingModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorListingModel.fromJson).toList();

BrandModel deserializeBrandModel(Map<String, dynamic> json) =>
    BrandModel.fromJson(json);

BrandBudgetModel deserializeBrandBudgetModel(Map<String, dynamic> json) =>
    BrandBudgetModel.fromJson(json);

SponsorStatementPageModel deserializeSponsorStatementPageModel(
  Map<String, dynamic> json,
) => SponsorStatementPageModel.fromJson(json);

BrandDashboardModel deserializeBrandDashboardModel(Map<String, dynamic> json) =>
    BrandDashboardModel.fromJson(json);

SponsorCampaignModel deserializeSponsorCampaignModel(
  Map<String, dynamic> json,
) => SponsorCampaignModel.fromJson(json);

List<SponsorCampaignModel> deserializeSponsorCampaignModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorCampaignModel.fromJson).toList();

List<SponsorAvailableEventModel> deserializeSponsorAvailableEventModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorAvailableEventModel.fromJson).toList();

Map<String, dynamic> serializeSponsorBeaconRequest(
  SponsorBeaconRequest value,
) => value.toJson();

Map<String, dynamic> serializeSponsorEventsAttachRequest(
  SponsorEventsAttachRequest value,
) => value.toJson();

Map<String, dynamic> serializeSponsorCampaignRequest(
  SponsorCampaignRequest value,
) => value.toJson();

List<SponsorMissionModel> deserializeSponsorMissionModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorMissionModel.fromJson).toList();

SponsorMissionModel deserializeSponsorMissionModel(Map<String, dynamic> json) =>
    SponsorMissionModel.fromJson(json);

List<SponsorMissionTemplateModel> deserializeSponsorMissionTemplateModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorMissionTemplateModel.fromJson).toList();

List<MissionClaimModel> deserializeMissionClaimModelList(
  List<Map<String, dynamic>> json,
) => json.map(MissionClaimModel.fromJson).toList();

MissionClaimModel deserializeMissionClaimModel(Map<String, dynamic> json) =>
    MissionClaimModel.fromJson(json);

Map<String, dynamic> serializeSponsorMissionRequest(
  SponsorMissionRequest value,
) => value.toJson();

QuizAttemptModel deserializeQuizAttemptModel(Map<String, dynamic> json) =>
    QuizAttemptModel.fromJson(json);

QuizResultModel deserializeQuizResultModel(Map<String, dynamic> json) =>
    QuizResultModel.fromJson(json);

Map<String, dynamic> serializeQuizAnswersRequest(QuizAnswersRequest value) =>
    value.toJson();

SponsorQuizModel deserializeSponsorQuizModel(Map<String, dynamic> json) =>
    SponsorQuizModel.fromJson(json);

List<SponsorPendingBrandModel> deserializeSponsorPendingBrandModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorPendingBrandModel.fromJson).toList();

List<SponsorQuizModel> deserializeSponsorQuizModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorQuizModel.fromJson).toList();

Map<String, dynamic> serializeBrandRejectRequest(BrandRejectRequest value) =>
    value.toJson();

Map<String, dynamic> serializeQuizRejectRequest(QuizRejectRequest value) =>
    value.toJson();

Map<String, dynamic> serializeSponsorQuizSaveRequest(
  SponsorQuizSaveRequest value,
) => value.toJson();

ConsentOfferModel deserializeConsentOfferModel(Map<String, dynamic> json) =>
    ConsentOfferModel.fromJson(json);

MediaConsentOfferModel deserializeMediaConsentOfferModel(
  Map<String, dynamic> json,
) => MediaConsentOfferModel.fromJson(json);

List<MediaConsentOfferModel> deserializeMediaConsentOfferModelList(
  List<Map<String, dynamic>> json,
) => json.map(MediaConsentOfferModel.fromJson).toList();

Map<String, dynamic> serializeMediaConsentRequest(MediaConsentRequest value) =>
    value.toJson();

SponsorConsentModel deserializeSponsorConsentModel(Map<String, dynamic> json) =>
    SponsorConsentModel.fromJson(json);

List<SponsorConsentModel> deserializeSponsorConsentModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorConsentModel.fromJson).toList();

List<BrandSummaryModel> deserializeBrandSummaryModelList(
  List<Map<String, dynamic>> json,
) => json.map(BrandSummaryModel.fromJson).toList();

List<SponsorPackageModel> deserializeSponsorPackageModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorPackageModel.fromJson).toList();

MissionPayoutSummaryModel deserializeMissionPayoutSummaryModel(
  Map<String, dynamic> json,
) => MissionPayoutSummaryModel.fromJson(json);

List<SponsorPlacementModel> deserializeSponsorPlacementModelList(
  List<Map<String, dynamic>> json,
) => json.map(SponsorPlacementModel.fromJson).toList();

Map<String, dynamic> serializeBrandCreateRequest(BrandCreateRequest value) =>
    value.toJson();

Map<String, dynamic> serializeBrandUpdateRequest(BrandUpdateRequest value) =>
    value.toJson();

Map<String, dynamic> serializeBrandMemberAddRequest(
  BrandMemberAddRequest value,
) => value.toJson();

Map<String, dynamic> serializeBrandMemberRoleRequest(
  BrandMemberRoleRequest value,
) => value.toJson();

/// Mirrors the backend `Speed`.
enum SponsorModelSpeed { BULLET, BLITZ, RAPID, CLASSICAL, UNKNOWN }

/// Mirrors the backend `SponsorCategoryPolicy`.
enum SponsorModelCategoryPolicy { ALLOWED, RESTRICTED, BLOCKED, UNKNOWN }

/// Mirrors the backend `SponsorStatus`.
enum SponsorModelStatus {
  DRAFT,
  PENDING_REVIEW,
  VERIFIED,
  RESTRICTED,
  REJECTED,
  CLOSED,
  UNKNOWN,
}

/// Mirrors the backend `SponsorRole`.
enum SponsorModelRole { OWNER, MANAGER, FINANCE, ANALYST, UNKNOWN }

/// Mirrors the backend `SponsorCampaignStatus`.
enum SponsorModelCampaignStatus { DRAFT, LIVE, COMPLETED, CANCELLED, UNKNOWN }

/// Mirrors the backend `MissionTemplate`. The catalog is closed on the server;
/// an unknown value here means this build predates a template, not that a brand
/// invented one.
enum SponsorModelMissionTemplate {
  FINISH_EVENT,
  PLAY_GAMES,
  SOLVE_PUZZLE,
  PUZZLE_STREAK,
  BRING_A_FRIEND,
  WATCH_MINUTES,
  BRAND_QUIZ,
  NEWSLETTER_OPT_IN,
  UNKNOWN,
}

/// Mirrors the backend `MissionRewardType`.
enum SponsorModelRewardType { CASH, PROMO_CODE, UNKNOWN }

/// Mirrors the backend `SponsorStatementKind`.
enum SponsorModelStatementKind {
  CAMPAIGN_RESERVED,
  CAMPAIGN_RELEASED,
  MISSION_PAID,
  FEE_CHARGED,
  BOOST_ESCROWED,
  BOOST_RELEASED,
  BOOST_PAID,
  UNKNOWN,
}

/// Mirrors the backend `SponsorQuizStatus`.
enum SponsorModelQuizStatus {
  DRAFT,
  PENDING_REVIEW,
  APPROVED,
  REJECTED,
  UNKNOWN,
}

/// Mirrors the backend `SponsorMissionStatus`.
enum SponsorModelMissionStatus {
  DRAFT,
  ACTIVE,
  EXHAUSTED,
  ENDED,
  REFUNDED,
  UNKNOWN,
}

/// Mirrors the backend `MissionClaimState`.
enum SponsorModelClaimState { ACTIVE, CLAIMABLE, PAID, EXPIRED, UNKNOWN }

/// Mirrors the backend `TournamentStatus`.
enum SponsorModelEventStatus {
  SCHEDULED,
  RUNNING,
  FINISHING,
  COMPLETED,
  CANCELED,
  UNKNOWN,
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorCompanyModel with _$SponsorCompanyModel {
  const factory SponsorCompanyModel({
    String? legalName,
    required String industry,
    String? headquarters,
    String? website,
    @Default(false) bool verified,
  }) = _SponsorCompanyModel;

  factory SponsorCompanyModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorCompanyModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPerkModel with _$SponsorPerkModel {
  const factory SponsorPerkModel({
    required String code,
    String? description,
    int? validUntil,
  }) = _SponsorPerkModel;

  factory SponsorPerkModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPerkModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorStatsModel with _$SponsorStatsModel {
  const factory SponsorStatsModel({
    @Default(0) double addedToPrizePools,
    @Default(0) int tournamentsSponsored,
    @Default(0) int playersReached,
    @Default(0) double biggestPrizePool,
  }) = _SponsorStatsModel;

  factory SponsorStatsModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorStatsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorEventModel with _$SponsorEventModel {
  const factory SponsorEventModel({
    required String id,
    required String name,
    required String slug,
    @JsonKey(unknownEnumValue: SponsorModelSpeed.UNKNOWN)
    required SponsorModelSpeed speed,
    @Default(0) int timeBaseMs,
    @Default(0) int timeIncrementMs,
    required int startsAt,
    // Sent all along and discarded until now: the public page receives events
    // already sorted into live / upcoming / past and never needed it. A
    // campaign's events arrive as one flat list, which does.
    @JsonKey(unknownEnumValue: SponsorModelEventStatus.UNKNOWN)
    @Default(SponsorModelEventStatus.UNKNOWN)
    SponsorModelEventStatus status,
    @Default(0) int players,
    @Default(0) double pool,
    @Default(0) double sponsorBoost,
    String? winnerNickname,

    // Both absent from a server that predates them; the row then draws the
    // start date and a bare nickname, as it always did.
    int? endsAt,
    String? winnerAvatarUrl,

    // Absent from a server that predates event classes; the row then draws no
    // chip.
    @JsonKey(unknownEnumValue: EventClassModel.UNKNOWN)
    @Default(EventClassModel.UNKNOWN)
    EventClassModel eventClass,
  }) = _SponsorEventModel;

  factory SponsorEventModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorEventModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPersonModel with _$SponsorPersonModel {
  const factory SponsorPersonModel({
    // Null from a server that predates it, which leaves nothing to open a
    // conversation with — so no "Message" either.
    int? userId,
    required String nickname,
    String? name,
    String? avatarUrl,
    @JsonKey(unknownEnumValue: SponsorModelRole.UNKNOWN)
    required SponsorModelRole role,
    @Default(false) bool acceptsMessages,
  }) = _SponsorPersonModel;

  factory SponsorPersonModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPersonModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorProfileModel with _$SponsorProfileModel {
  const factory SponsorProfileModel({
    required String slug,
    required String name,
    String? about,
    String? logoUrl,
    String? accent,
    @Default(false) bool verified,
    @Default('') String categoryLabel,
    int? sponsorSince,
    required SponsorCompanyModel company,
    SponsorPerkModel? perk,
    required SponsorStatsModel stats,
    @Default(<SponsorEventModel>[]) List<SponsorEventModel> live,
    @Default(<SponsorEventModel>[]) List<SponsorEventModel> upcoming,
    @Default(<SponsorEventModel>[]) List<SponsorEventModel> past,
    @Default(0) int totalTournaments,
    SponsorPersonModel? person,
  }) = _SponsorProfileModel;

  factory SponsorProfileModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorProfileModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorListingModel with _$SponsorListingModel {
  const factory SponsorListingModel({
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    @Default('') String categoryLabel,
  }) = _SponsorListingModel;

  factory SponsorListingModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorListingModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPackageModel with _$SponsorPackageModel {
  const factory SponsorPackageModel({
    required String id,
    required String name,
    double? fromUsd,
    String? per,
    @Default(false) bool featured,
    @Default(false) bool selfServe,
    @Default(<String>[]) List<String> features,
    double? minBudget,
    int? periodDays,
  }) = _SponsorPackageModel;

  factory SponsorPackageModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPackageModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPlacementModel with _$SponsorPlacementModel {
  const factory SponsorPlacementModel({
    required String id,
    @Default(false) bool live,
  }) = _SponsorPlacementModel;

  factory SponsorPlacementModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPlacementModelFromJson(json);
}

/// What an event's missions have paid, read off the public summary.
///
/// Absent numbers are zero and an absent `closed` is open: the server omits
/// nulls, and a summary with nothing in it must read as "nothing to show", not
/// fail.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class MissionPayoutSummaryModel with _$MissionPayoutSummaryModel {
  const factory MissionPayoutSummaryModel({
    @Default(0) int claimedToday,
    @Default(0) double paidToday,
    @Default(0) double paidTotal,
    @Default(0) int players,
    @Default(false) bool closed,
  }) = _MissionPayoutSummaryModel;

  factory MissionPayoutSummaryModel.fromJson(Map<String, dynamic> json) =>
      _$MissionPayoutSummaryModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class BrandSummaryModel with _$BrandSummaryModel {
  const factory BrandSummaryModel({
    required int id,
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    @JsonKey(unknownEnumValue: SponsorModelStatus.UNKNOWN)
    required SponsorModelStatus status,
    @JsonKey(unknownEnumValue: SponsorModelRole.UNKNOWN)
    required SponsorModelRole myRole,
    @Default(false) bool canSpend,
  }) = _BrandSummaryModel;

  factory BrandSummaryModel.fromJson(Map<String, dynamic> json) =>
      _$BrandSummaryModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class BrandMemberModel with _$BrandMemberModel {
  const factory BrandMemberModel({
    required int userId,
    required String nickname,
    String? avatarUrl,
    @JsonKey(unknownEnumValue: SponsorModelRole.UNKNOWN)
    required SponsorModelRole role,
    @Default(false) bool isBilling,
    int? acceptedAt,
  }) = _BrandMemberModel;

  factory BrandMemberModel.fromJson(Map<String, dynamic> json) =>
      _$BrandMemberModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class BrandModel with _$BrandModel {
  const factory BrandModel({
    required int id,
    required String slug,
    required String name,
    String? legalName,
    String? about,
    @Default('') String category,
    @Default('') String categoryLabel,
    @JsonKey(unknownEnumValue: SponsorModelCategoryPolicy.UNKNOWN)
    required SponsorModelCategoryPolicy categoryPolicy,
    @JsonKey(unknownEnumValue: SponsorModelStatus.UNKNOWN)
    required SponsorModelStatus status,
    String? logoUrl,
    String? accent,
    String? website,
    String? headquarters,
    String? perkCode,
    String? perkDescription,
    int? perkValidUntil,
    int? verifiedAt,
    int? sponsorSince,
    @Default(false) bool canSpend,
    @JsonKey(unknownEnumValue: SponsorModelRole.UNKNOWN)
    required SponsorModelRole myRole,
    @Default(<BrandMemberModel>[]) List<BrandMemberModel> members,
  }) = _BrandModel;

  factory BrandModel.fromJson(Map<String, dynamic> json) =>
      _$BrandModelFromJson(json);
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class BrandBudgetModel with _$BrandBudgetModel {
  const factory BrandBudgetModel({
    @Default(0) double reserved,
    @Default(0) double spent,
    @Default(0) double refunded,
    String? heldBy,
    @Default(false) bool moneyEnabled,
    @Default(0) double maxEventBoost,
    @Default(0) double minEventBoost,
  }) = _BrandBudgetModel;

  factory BrandBudgetModel.fromJson(Map<String, dynamic> json) =>
      _$BrandBudgetModelFromJson(json);
}

/// The brand's private dashboard.
///
/// [impressions], [clicks] and [clickThroughRate] arrive with EG-785 and are
/// null from an older server. [reasonNoRate] is null once there is a rate, and
/// otherwise says why there is none.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class BrandDashboardModel with _$BrandDashboardModel {
  const factory BrandDashboardModel({
    @Default(0) int pageOpens,
    @Default(0) int perkCopies,
    @Default(0) int playersReached,
    @Default(0) int tournamentJoins,
    @Default(0) int tournamentsFunded,
    @Default(0) double spent,
    double? costPerPlayer,
    @Default(<int>[]) List<int> dailyOpens,
    @Default('') String reasonNoRate,
    int? impressions,
    int? clicks,
    double? clickThroughRate,
  }) = _BrandDashboardModel;

  factory BrandDashboardModel.fromJson(Map<String, dynamic> json) =>
      _$BrandDashboardModelFromJson(json);
}

/// A run of sponsorship: a budget, and the events it paid for.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorCampaignModel with _$SponsorCampaignModel {
  const factory SponsorCampaignModel({
    required int id,
    required String name,
    @JsonKey(unknownEnumValue: SponsorModelCampaignStatus.UNKNOWN)
    required SponsorModelCampaignStatus status,
    @Default(0) double prizeBoostBudget,
    @Default(0) double missionBudget,
    @Default(0) double committedMissions,
    @Default(0) double committedBoost,
    @Default(0) double spentBoost,
    @Default(0) double refundedBoost,
    @Default(0) double remainingBudget,
    @Default(0) double feeAmount,
    @Default(false) bool editable,
    int? fundedAt,
    int? settledAt,
    String? packageId,
    int? endsAt,
    @Default(false) bool takesEvents,
    @Default(<SponsorCampaignEventModel>[])
    List<SponsorCampaignEventModel> events,
    @Default(<String>[]) List<String> launchBlockers,
    @Default(<String>[]) List<String> closeBlockers,
    @Default(<String>[]) List<String> blockingTournamentIds,
    @Default(<CampaignCheckModel>[]) List<CampaignCheckModel> checks,
  }) = _SponsorCampaignModel;

  factory SponsorCampaignModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorCampaignModelFromJson(json);
}

/// One gate's verdict. The words stay strings here and are read into enums by
/// the mapper, so a word this build predates cannot fail the whole campaign.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class CampaignCheckModel with _$CampaignCheckModel {
  const factory CampaignCheckModel({
    required int gate,
    @Default('') String status,
    @Default('') String code,
  }) = _CampaignCheckModel;

  factory CampaignCheckModel.fromJson(Map<String, dynamic> json) =>
      _$CampaignCheckModelFromJson(json);
}

/// One tournament inside a campaign, and what the boost did there.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorCampaignEventModel with _$SponsorCampaignEventModel {
  const factory SponsorCampaignEventModel({
    required String tournamentId,
    @Default(0) double boost,
    @Default(0) double paidAmount,
    @Default(0) double refundedAmount,
    @Default(false) bool settled,
    SponsorEventModel? tournament,
  }) = _SponsorCampaignEventModel;

  factory SponsorCampaignEventModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorCampaignEventModelFromJson(json);
}

/// One upcoming event of the brand, offered to a campaign.
///
/// [blockedReason] is the wire word (`YOUTH_MONEY_MISSION`, `YOUTH_CATEGORY`,
/// `CAMPAIGN_CLOSED`), left out when the event can be added.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorAvailableEventModel with _$SponsorAvailableEventModel {
  const factory SponsorAvailableEventModel({
    required SponsorEventModel tournament,
    String? blockedReason,
  }) = _SponsorAvailableEventModel;

  factory SponsorAvailableEventModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorAvailableEventModelFromJson(json);
}

/// One batch for the sponsor beacon (EG-785): `POST /sponsors/beacon`.
@Freezed(copyWith: false, equal: false)
abstract class SponsorBeaconRequest with _$SponsorBeaconRequest {
  @JsonSerializable(explicitToJson: true)
  const factory SponsorBeaconRequest({
    required List<SponsorBeaconEventRequest> events,
  }) = _SponsorBeaconRequest;

  factory SponsorBeaconRequest.fromJson(Map<String, dynamic> json) =>
      _$SponsorBeaconRequestFromJson(json);
}

/// One impression or click: the brand's slug and the placement's and kind's
/// wire words.
@Freezed(copyWith: false, equal: false)
abstract class SponsorBeaconEventRequest with _$SponsorBeaconEventRequest {
  const factory SponsorBeaconEventRequest({
    required String brand,
    required String placement,
    required String kind,
  }) = _SponsorBeaconEventRequest;

  factory SponsorBeaconEventRequest.fromJson(Map<String, dynamic> json) =>
      _$SponsorBeaconEventRequestFromJson(json);
}

/// Putting events into a campaign. The server refuses a property it does not
/// know, so this carries the ids and nothing else.
@Freezed(copyWith: false, equal: false)
abstract class SponsorEventsAttachRequest with _$SponsorEventsAttachRequest {
  const factory SponsorEventsAttachRequest({
    required List<String> tournamentIds,
  }) = _SponsorEventsAttachRequest;

  factory SponsorEventsAttachRequest.fromJson(Map<String, dynamic> json) =>
      _$SponsorEventsAttachRequestFromJson(json);
}

/// Adding somebody to the team, by the nickname the owner types.
///
/// [role] is the wire word (`OWNER`, `MANAGER`, `FINANCE`, `ANALYST`).
@Freezed(copyWith: false, equal: false)
abstract class BrandMemberAddRequest with _$BrandMemberAddRequest {
  const factory BrandMemberAddRequest({
    required String nickname,
    required String role,
  }) = _BrandMemberAddRequest;

  factory BrandMemberAddRequest.fromJson(Map<String, dynamic> json) =>
      _$BrandMemberAddRequestFromJson(json);
}

/// Moving a member to another role.
@Freezed(copyWith: false, equal: false)
abstract class BrandMemberRoleRequest with _$BrandMemberRoleRequest {
  const factory BrandMemberRoleRequest({required String role}) =
      _BrandMemberRoleRequest;

  factory BrandMemberRoleRequest.fromJson(Map<String, dynamic> json) =>
      _$BrandMemberRoleRequestFromJson(json);
}

/// Opening or editing a campaign. The budget is a promise, not a payment.
@Freezed(copyWith: false, equal: false)
abstract class SponsorCampaignRequest with _$SponsorCampaignRequest {
  const factory SponsorCampaignRequest({
    required String name,
    required double prizeBoostBudget,
    @Default(0) double missionBudget,

    /// Create only. The server's update body rejects a property it does not
    /// know, so the update never sets this and the null is left out.
    @JsonKey(includeIfNull: false) String? packageId,
  }) = _SponsorCampaignRequest;

  factory SponsorCampaignRequest.fromJson(Map<String, dynamic> json) =>
      _$SponsorCampaignRequestFromJson(json);
}

/// One mission a brand bought, as its own dashboard shows it.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorMissionModel with _$SponsorMissionModel {
  const factory SponsorMissionModel({
    required int id,
    @JsonKey(unknownEnumValue: SponsorModelMissionTemplate.UNKNOWN)
    required SponsorModelMissionTemplate template,
    @Default('') String category,
    @Default('') String integrity,
    @JsonKey(unknownEnumValue: SponsorModelMissionStatus.UNKNOWN)
    required SponsorModelMissionStatus status,
    String? tournamentId,
    @JsonKey(unknownEnumValue: SponsorModelRewardType.UNKNOWN)
    @Default(SponsorModelRewardType.CASH)
    SponsorModelRewardType rewardType,
    @Default(0) double rewardAmount,
    @Default(1) int threshold,
    @Default(1) int capPerPlayer,
    int? capPerDay,
    @Default(0) double totalBudget,
    @Default(0) double paid,
    @Default(0) double committed,
    @Default(0) double refunded,
    @Default(0) int minReputation,
    @Default(0) int minAccountAgeDays,
    @Default(false) bool requiresJoinedEvent,
    @Default(0) int claimsReached,
    @Default(0) int claimsPaid,
    @JsonKey(unknownEnumValue: SponsorModelQuizStatus.UNKNOWN)
    SponsorModelQuizStatus? quizStatus,
  }) = _SponsorMissionModel;

  factory SponsorMissionModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorMissionModelFromJson(json);
}

/// What a brand may buy, and whether this deployment can measure it.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorMissionTemplateModel with _$SponsorMissionTemplateModel {
  const factory SponsorMissionTemplateModel({
    @JsonKey(unknownEnumValue: SponsorModelMissionTemplate.UNKNOWN)
    required SponsorModelMissionTemplate template,
    @Default('') String category,
    @Default('') String integrity,
    @Default('') String verify,
    @Default(false) bool eventScoped,
    @Default(1) int defaultThreshold,
    @Default(false) bool thresholdSettable,
    @Default(false) bool available,
    @Default(false) bool paysCode,
    @Default(false) bool needsReview,
    @Default('') String trigger,
    @Default('') String reward,
    @Default(1) int capPerPlayer,
  }) = _SponsorMissionTemplateModel;

  factory SponsorMissionTemplateModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorMissionTemplateModelFromJson(json);
}

/// One player's standing on one mission.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class MissionClaimModel with _$MissionClaimModel {
  const factory MissionClaimModel({
    required int claimId,
    required int missionId,
    @JsonKey(unknownEnumValue: SponsorModelMissionTemplate.UNKNOWN)
    required SponsorModelMissionTemplate template,
    @Default('') String category,
    String? tournamentId,
    @JsonKey(unknownEnumValue: SponsorModelClaimState.UNKNOWN)
    required SponsorModelClaimState state,
    @Default(0) int progress,
    @Default(1) int threshold,
    @JsonKey(unknownEnumValue: SponsorModelRewardType.UNKNOWN)
    @Default(SponsorModelRewardType.CASH)
    SponsorModelRewardType rewardType,
    @Default(0) double rewardAmount,
    @Default(0) double fundLeft,
    @Default(0) double fundTotal,
    @Default(false) bool exhausted,
    String? rewardCode,
    @Default(false) bool needsQuiz,
    @Default(false) bool needsConsent,
    @Default(false) bool credited,
  }) = _MissionClaimModel;

  factory MissionClaimModel.fromJson(Map<String, dynamic> json) =>
      _$MissionClaimModelFromJson(json);
}

/// Buying a mission.
@Freezed(copyWith: false, equal: false)
abstract class SponsorMissionRequest with _$SponsorMissionRequest {
  const factory SponsorMissionRequest({
    required String template,
    String? tournamentId,
    required double rewardAmount,
    required double totalBudget,
    @Default(1) int threshold,
    @Default(1) int capPerPlayer,
    int? capPerDay,
    int? minReputation,
    int? minAccountAgeDays,
    @Default(false) bool requiresJoinedEvent,
    @Default(<String>[]) List<String> promoCodes,
  }) = _SponsorMissionRequest;

  factory SponsorMissionRequest.fromJson(Map<String, dynamic> json) =>
      _$SponsorMissionRequestFromJson(json);
}

/// Registering a brand. The address is derived from the name, never chosen.
@Freezed(copyWith: false, equal: false)
abstract class BrandCreateRequest with _$BrandCreateRequest {
  const factory BrandCreateRequest({
    required String name,
    String? legalName,
    String? about,
    required String category,
    String? website,
    String? headquarters,
  }) = _BrandCreateRequest;

  factory BrandCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$BrandCreateRequestFromJson(json);
}

/// Editing a brand. A null field is "not shown on this form", never "clear it".
@Freezed(copyWith: false, equal: false)
abstract class BrandUpdateRequest with _$BrandUpdateRequest {
  const factory BrandUpdateRequest({
    String? name,
    String? legalName,
    String? about,
    String? category,
    String? website,
    String? headquarters,
    String? accent,
    String? perkCode,
    String? perkDescription,
    int? perkValidUntil,
  }) = _BrandUpdateRequest;

  factory BrandUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$BrandUpdateRequestFromJson(json);
}

/// A quiz as the brand composing it sees it — answer key and all.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorQuizModel with _$SponsorQuizModel {
  const factory SponsorQuizModel({
    required int missionId,
    @Default('') String title,
    @JsonKey(unknownEnumValue: SponsorModelQuizStatus.UNKNOWN)
    required SponsorModelQuizStatus status,
    @Default(1) int passScore,
    @Default(false) bool editable,
    String? reviewNote,
    @Default(<SponsorQuizQuestionModel>[])
    List<SponsorQuizQuestionModel> questions,
    @Default(0) int codesLeft,
    @Default(0) int codesTotal,
    String? brandSlug,
    String? brandName,
  }) = _SponsorQuizModel;

  factory SponsorQuizModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorQuizModelFromJson(json);
}

/// One question. [correctIndex] is null on everything a player receives — the
/// answer key never leaves the server.
@Freezed(copyWith: false, equal: false)
abstract class SponsorQuizQuestionModel with _$SponsorQuizQuestionModel {
  const factory SponsorQuizQuestionModel({
    @Default('') String prompt,
    @Default(<String>[]) List<String> options,
    int? correctIndex,
  }) = _SponsorQuizQuestionModel;

  factory SponsorQuizQuestionModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorQuizQuestionModelFromJson(json);
}

/// Writing a quiz.
@Freezed(copyWith: false, equal: false)
abstract class SponsorQuizSaveRequest with _$SponsorQuizSaveRequest {
  const factory SponsorQuizSaveRequest({
    required String title,
    @Default(1) int passScore,
    @Default(<SponsorQuizQuestionModel>[])
    List<SponsorQuizQuestionModel> questions,
  }) = _SponsorQuizSaveRequest;

  factory SponsorQuizSaveRequest.fromJson(Map<String, dynamic> json) =>
      _$SponsorQuizSaveRequestFromJson(json);
}

/// The quiz as a player is served it, with no answers in it.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class QuizAttemptModel with _$QuizAttemptModel {
  const factory QuizAttemptModel({
    required int missionId,
    @Default('') String title,
    @Default(1) int passScore,
    @Default(<SponsorQuizQuestionModel>[])
    List<SponsorQuizQuestionModel> questions,
  }) = _QuizAttemptModel;

  factory QuizAttemptModel.fromJson(Map<String, dynamic> json) =>
      _$QuizAttemptModelFromJson(json);
}

/// The answers, in question order. Graded on the server.
@Freezed(copyWith: false, equal: false)
abstract class QuizAnswersRequest with _$QuizAnswersRequest {
  const factory QuizAnswersRequest({@Default(<int>[]) List<int> answers}) =
      _QuizAnswersRequest;

  factory QuizAnswersRequest.fromJson(Map<String, dynamic> json) =>
      _$QuizAnswersRequestFromJson(json);
}

/// How it went. How many, never which — naming the miss would make the quiz
/// brute-forceable one question at a time.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class QuizResultModel with _$QuizResultModel {
  const factory QuizResultModel({
    @Default(false) bool passed,
    @Default(0) int correct,
    @Default(1) int passScore,
  }) = _QuizResultModel;

  factory QuizResultModel.fromJson(Map<String, dynamic> json) =>
      _$QuizResultModelFromJson(json);
}

/// What a brand is asking for, in the words the player would agree to.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class ConsentOfferModel with _$ConsentOfferModel {
  const factory ConsentOfferModel({
    required int missionId,
    @Default('') String sponsorName,
    @Default('') String purpose,
    @Default('') String shares,
    @Default('') String text,
    @Default('') String textVersion,
    @Default(false) bool granted,
  }) = _ConsentOfferModel;

  factory ConsentOfferModel.fromJson(Map<String, dynamic> json) =>
      _$ConsentOfferModelFromJson(json);
}

/// What a brand asks a winner after its event, for one purpose.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class MediaConsentOfferModel with _$MediaConsentOfferModel {
  const factory MediaConsentOfferModel({
    required int campaignId,
    @Default('') String sponsorSlug,
    @Default('') String sponsorName,
    required String tournamentId,
    @Default(0) int place,
    @Default('') String purpose,
    @Default('') String shares,
    @Default('') String text,
    @Default('') String textVersion,
    @Default(false) bool granted,
    int? consentId,
    int? grantedAt,
  }) = _MediaConsentOfferModel;

  factory MediaConsentOfferModel.fromJson(Map<String, dynamic> json) =>
      _$MediaConsentOfferModelFromJson(json);
}

/// A winner agreeing to be named. The server refuses a property it does not
/// know, so this carries exactly these two.
@Freezed(copyWith: false, equal: false)
abstract class MediaConsentRequest with _$MediaConsentRequest {
  const factory MediaConsentRequest({
    required int campaignId,
    required String purpose,
  }) = _MediaConsentRequest;

  factory MediaConsentRequest.fromJson(Map<String, dynamic> json) =>
      _$MediaConsentRequestFromJson(json);
}

/// One consent on record, withdrawn or not.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorConsentModel with _$SponsorConsentModel {
  const factory SponsorConsentModel({
    required int id,
    String? sponsorSlug,
    String? sponsorName,
    @Default('') String purpose,
    @Default('') String shares,
    @Default('') String text,
    @Default('') String textVersion,
    @Default(0) int grantedAt,
    int? withdrawnAt,
    String? nickname,
    int? campaignId,
  }) = _SponsorConsentModel;

  factory SponsorConsentModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorConsentModelFromJson(json);
}

/// Mirrors the backend `MissionPushDto.Kind`.
enum SponsorModelMissionPushKind { PROGRESS, CLAIMABLE, PAID, FUND, UNKNOWN }

/// One frame on `/topic/user/{id}/missions`.
///
/// [claim] is the recipient's own claim after the change and is absent on a
/// fund frame; the server omits null fields rather than sending them.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class MissionPushModel with _$MissionPushModel {
  const factory MissionPushModel({
    @JsonKey(unknownEnumValue: SponsorModelMissionPushKind.UNKNOWN)
    required SponsorModelMissionPushKind kind,
    required int missionId,
    MissionClaimModel? claim,
    @Default(0) double fundLeft,
    @Default(0) double fundTotal,
    @Default(false) bool exhausted,
    @Default(false) bool ended,
  }) = _MissionPushModel;

  factory MissionPushModel.fromJson(Map<String, dynamic> json) =>
      _$MissionPushModelFromJson(json);
}

/// A brand in the reviewers' queue. The server omits what it does not have.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorPendingBrandModel with _$SponsorPendingBrandModel {
  const factory SponsorPendingBrandModel({
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    String? website,
    @Default('') String categoryLabel,
    int? submittedAt,
    @Default(0) int members,
  }) = _SponsorPendingBrandModel;

  factory SponsorPendingBrandModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorPendingBrandModelFromJson(json);
}

/// Sending a brand back. The reason is kept in the audit log, not shown.
@Freezed(copyWith: false, equal: false)
abstract class BrandRejectRequest with _$BrandRejectRequest {
  const factory BrandRejectRequest({
    @JsonKey(includeIfNull: false) String? reason,
  }) = _BrandRejectRequest;

  factory BrandRejectRequest.fromJson(Map<String, dynamic> json) =>
      _$BrandRejectRequestFromJson(json);
}

/// Sending a quiz back. The note is what the brand reads.
@Freezed(copyWith: false, equal: false)
abstract class QuizRejectRequest with _$QuizRejectRequest {
  const factory QuizRejectRequest({
    @JsonKey(includeIfNull: false) String? note,
  }) = _QuizRejectRequest;

  factory QuizRejectRequest.fromJson(Map<String, dynamic> json) =>
      _$QuizRejectRequestFromJson(json);
}

/// One line of the money statement. The server leaves a null field out of the
/// JSON, so every optional one is parsed as absent.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorStatementRowModel with _$SponsorStatementRowModel {
  const factory SponsorStatementRowModel({
    @Default(0) int id,
    required int at,
    @JsonKey(unknownEnumValue: SponsorModelStatementKind.UNKNOWN)
    @Default(SponsorModelStatementKind.UNKNOWN)
    SponsorModelStatementKind kind,
    @Default(0) double amount,
    int? campaignId,
    String? campaignName,
    String? tournamentId,
    String? tournamentName,
    @Default('') String payer,
    @Default(false) bool mixed,
  }) = _SponsorStatementRowModel;

  factory SponsorStatementRowModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorStatementRowModelFromJson(json);
}

/// One page of the money statement.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SponsorStatementPageModel with _$SponsorStatementPageModel {
  const factory SponsorStatementPageModel({
    @Default(<SponsorStatementRowModel>[]) List<SponsorStatementRowModel> items,
    @Default(false) bool hasMore,
    String? nextCursor,
  }) = _SponsorStatementPageModel;

  factory SponsorStatementPageModel.fromJson(Map<String, dynamic> json) =>
      _$SponsorStatementPageModelFromJson(json);
}
