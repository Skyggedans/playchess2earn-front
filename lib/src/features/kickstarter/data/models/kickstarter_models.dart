// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

part 'kickstarter_models.freezed.dart';
part 'kickstarter_models.g.dart';

/// The Kickstarter module's wire shapes (EG-874, EG-875). Enums travel as the
/// server's upper-case words and are read by the mapper's converters.
@Freezed(copyWith: false, equal: false)
abstract class CreatorPlatformModel with _$CreatorPlatformModel {
  const factory CreatorPlatformModel({
    required String platform,
    required String url,
    int? audience,
  }) = _CreatorPlatformModel;

  factory CreatorPlatformModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorPlatformModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class CreatorApplicationModel with _$CreatorApplicationModel {
  const factory CreatorApplicationModel({
    required String displayName,
    required String nickname,
    required String email,
    required String country,
    required List<CreatorPlatformModel> platforms,
    required String contentLanguage,
    String? comment,
    required bool hasAcceptedTerms,
    required bool hasAcceptedDataProcessing,
    required bool hasPledgedAdDisclosure,
    String? website,
  }) = _CreatorApplicationModel;

  factory CreatorApplicationModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorApplicationModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ConfirmTokenModel with _$ConfirmTokenModel {
  const factory ConfirmTokenModel({required String token}) = _ConfirmTokenModel;

  factory ConfirmTokenModel.fromJson(Map<String, dynamic> json) =>
      _$ConfirmTokenModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class CreatorPublicationModel with _$CreatorPublicationModel {
  const factory CreatorPublicationModel({
    required int id,
    required String url,
    required String platform,
    required String publishedOn,
    required bool verified,
  }) = _CreatorPublicationModel;

  factory CreatorPublicationModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorPublicationModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class NewPublicationModel with _$NewPublicationModel {
  const factory NewPublicationModel({
    required String url,
    required String platform,
    required String publishedOn,
  }) = _NewPublicationModel;

  factory NewPublicationModel.fromJson(Map<String, dynamic> json) =>
      _$NewPublicationModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class CreatorDashboardModel with _$CreatorDashboardModel {
  const factory CreatorDashboardModel({
    required String status,
    required bool isEmailConfirmed,
    @Default([]) List<String> links,
    @Default(0) int clicks,
    @Default(0) int subscriptions,
    @Default(0) int pledges,
    @Default(0) int pledgedCents,
    int? estimatedShareCents,
    @Default([]) List<CreatorPublicationModel> publications,
  }) = _CreatorDashboardModel;

  factory CreatorDashboardModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorDashboardModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class AdminCreatorModel with _$AdminCreatorModel {
  const factory AdminCreatorModel({
    required int id,
    required String nickname,
    String? displayName,
    required String email,
    String? country,
    String? contentLanguage,
    String? comment,
    required String status,
    required bool isEmailConfirmed,
    int? appliedAt,
    @Default([]) List<CreatorPlatformModel> platforms,
    @Default([]) List<String> tags,
    @Default([]) List<CreatorPublicationModel> publications,
  }) = _AdminCreatorModel;

  factory AdminCreatorModel.fromJson(Map<String, dynamic> json) =>
      _$AdminCreatorModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TagFunnelModel with _$TagFunnelModel {
  const factory TagFunnelModel({
    required String tag,
    @Default(0) int clicks,
    @Default(0) int subscriptions,
  }) = _TagFunnelModel;

  factory TagFunnelModel.fromJson(Map<String, dynamic> json) =>
      _$TagFunnelModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class CreatorFunnelRowModel with _$CreatorFunnelRowModel {
  const factory CreatorFunnelRowModel({
    int? influencerId,
    String? nickname,
    @Default(0) int clicks,
    @Default(0) int subscriptions,
    @Default(0) int pledges,
    @Default(0) int pledgedCents,
    double? clickToPledgePercent,
    @Default([]) List<String> flags,
    @Default([]) List<TagFunnelModel> tags,
  }) = _CreatorFunnelRowModel;

  factory CreatorFunnelRowModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorFunnelRowModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class TagResultModel with _$TagResultModel {
  const factory TagResultModel({
    required String tag,
    required int pledges,
    required int amountCents,
    @Default(0) int droppedPledges,
    @Default(0) int droppedCents,
    @Default(0) int minTierPledges,
    @Default(0) int minTierCents,
  }) = _TagResultModel;

  factory TagResultModel.fromJson(Map<String, dynamic> json) =>
      _$TagResultModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class CreatorShareModel with _$CreatorShareModel {
  const factory CreatorShareModel({
    required int influencerId,
    String? nickname,
    required int basisCents,
    required int shareCents,
    required bool isEligible,
    required bool isBelowThreshold,
  }) = _CreatorShareModel;

  factory CreatorShareModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorShareModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class CreatorPoolModel with _$CreatorPoolModel {
  const factory CreatorPoolModel({
    required int poolCents,
    required int totalBasisCents,
    required int remainderCents,
    @Default([]) List<CreatorShareModel> shares,
  }) = _CreatorPoolModel;

  factory CreatorPoolModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorPoolModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class CreatorPayoutModel with _$CreatorPayoutModel {
  const factory CreatorPayoutModel({
    required int id,
    required int influencerId,
    String? nickname,
    required int amountCents,
    required String status,
    String? paidOn,
    String? method,
    String? comment,
  }) = _CreatorPayoutModel;

  factory CreatorPayoutModel.fromJson(Map<String, dynamic> json) =>
      _$CreatorPayoutModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class PayoutUpdateModel with _$PayoutUpdateModel {
  const factory PayoutUpdateModel({
    required String status,
    String? paidOn,
    String? method,
    String? comment,
  }) = _PayoutUpdateModel;

  factory PayoutUpdateModel.fromJson(Map<String, dynamic> json) =>
      _$PayoutUpdateModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class KickstarterCampaignModel with _$KickstarterCampaignModel {
  const factory KickstarterCampaignModel({
    required String status,
    String? kickstarterUrl,
    int? goalCents,
    int? pledgedCents,
    int? backersCount,
    int? collectedCents,
    int? poolBasisPoints,
    int? payoutThresholdCents,
    bool? excludeMinimumTier,
    bool? showSubscriberCount,
    int? subscriberCountThreshold,
    bool? isEmbedEnabled,
  }) = _KickstarterCampaignModel;

  factory KickstarterCampaignModel.fromJson(Map<String, dynamic> json) =>
      _$KickstarterCampaignModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class KickstarterFaqItemModel with _$KickstarterFaqItemModel {
  const factory KickstarterFaqItemModel({
    required String question,
    @Default('') String answer,
  }) = _KickstarterFaqItemModel;

  factory KickstarterFaqItemModel.fromJson(Map<String, dynamic> json) =>
      _$KickstarterFaqItemModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class KickstarterTierModel with _$KickstarterTierModel {
  const factory KickstarterTierModel({
    required String name,
    @Default('') String description,
    @Default('[TBD]') String price,
    @Default('[TBD]') String delivery,
  }) = _KickstarterTierModel;

  factory KickstarterTierModel.fromJson(Map<String, dynamic> json) =>
      _$KickstarterTierModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class KickstarterPollModel with _$KickstarterPollModel {
  const factory KickstarterPollModel({
    required String question,
    @Default([]) List<String> options,
    @Default([]) List<int> counts,
    @Default(false) bool isOpen,
    int? myChoice,
  }) = _KickstarterPollModel;

  factory KickstarterPollModel.fromJson(Map<String, dynamic> json) =>
      _$KickstarterPollModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class KickstarterLandingModel with _$KickstarterLandingModel {
  const factory KickstarterLandingModel({
    required KickstarterCampaignModel campaign,
    int? subscriberCount,
    @Default([]) List<KickstarterFaqItemModel> faq,
    @Default([]) List<KickstarterTierModel> tiers,
    KickstarterPollModel? poll,
  }) = _KickstarterLandingModel;

  factory KickstarterLandingModel.fromJson(Map<String, dynamic> json) =>
      _$KickstarterLandingModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class KickstarterContentModel with _$KickstarterContentModel {
  const factory KickstarterContentModel({
    String? faqText,
    String? tiersText,
    String? pollQuestion,
    String? pollOptionsText,
    @Default(false) bool isPollOpen,
  }) = _KickstarterContentModel;

  factory KickstarterContentModel.fromJson(Map<String, dynamic> json) =>
      _$KickstarterContentModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class SubscribeModel with _$SubscribeModel {
  const factory SubscribeModel({
    required String email,
    String? refTag,
    String? website,
  }) = _SubscribeModel;

  factory SubscribeModel.fromJson(Map<String, dynamic> json) =>
      _$SubscribeModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class VoteModel with _$VoteModel {
  const factory VoteModel({required int optionIndex, String? email}) =
      _VoteModel;

  factory VoteModel.fromJson(Map<String, dynamic> json) =>
      _$VoteModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class ShareLinkModel with _$ShareLinkModel {
  const factory ShareLinkModel({required String tag, required String url}) =
      _ShareLinkModel;

  factory ShareLinkModel.fromJson(Map<String, dynamic> json) =>
      _$ShareLinkModelFromJson(json);
}
