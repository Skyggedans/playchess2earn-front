import 'package:freezed_annotation/freezed_annotation.dart';

part 'kickstarter.freezed.dart';

/// Where a creator publishes (EG-875). [unknown] is a word this build has not
/// heard of yet, so a new server value never blanks a page.
enum CreatorPlatform {
  youtube,
  tiktok,
  instagram,
  x,
  telegram,
  twitch,
  other,
  unknown,
}

enum CreatorStatus { pending, approved, rejected, unknown }

/// The campaign's state, which every button and link on the site follows.
enum KickstarterCampaignStatus { prelaunch, live, funded, ended, unknown }

enum CreatorPayoutStatus { toPay, paid, unknown }

/// A pattern in a creator's numbers worth a second look before paying.
enum CreatorActivityFlag {
  highDroppedShare,
  mostlyMinimumPledges,
  clicksWithoutConversion,
  unknown,
}

@Freezed(fromJson: false, toJson: false)
abstract class CreatorPlatformEntry with _$CreatorPlatformEntry {
  const factory CreatorPlatformEntry({
    required CreatorPlatform platform,
    required String url,
    int? audience,
  }) = _CreatorPlatformEntry;
}

/// What the program's sign-up form sends. Nothing a payout needs: bank details
/// and documents are asked for later, and only from creators owed money.
@Freezed(fromJson: false, toJson: false)
abstract class CreatorApplication with _$CreatorApplication {
  const factory CreatorApplication({
    required String displayName,
    required String nickname,
    required String email,
    required String country,
    required List<CreatorPlatformEntry> platforms,
    required String contentLanguage,
    String? comment,
    required bool hasAcceptedTerms,
    required bool hasAcceptedDataProcessing,
    required bool hasPledgedAdDisclosure,

    /// The honeypot the form hides from people; a bot fills it.
    String? website,
  }) = _CreatorApplication;
}

@Freezed(fromJson: false, toJson: false)
abstract class CreatorPublication with _$CreatorPublication {
  const factory CreatorPublication({
    required int id,
    required String url,
    required CreatorPlatform platform,
    required DateTime publishedOn,
    required bool verified,
  }) = _CreatorPublication;
}

/// A creator's own numbers. Money in US cents.
@Freezed(fromJson: false, toJson: false)
abstract class CreatorDashboard with _$CreatorDashboard {
  const factory CreatorDashboard({
    required CreatorStatus status,
    required bool isEmailConfirmed,
    required List<String> links,
    required int clicks,
    required int subscriptions,
    required int pledges,
    required int pledgedCents,
    int? estimatedShareCents,
    required List<CreatorPublication> publications,
  }) = _CreatorDashboard;
}

@Freezed(fromJson: false, toJson: false)
abstract class AdminCreator with _$AdminCreator {
  const factory AdminCreator({
    required int id,
    required String nickname,
    String? displayName,
    required String email,
    String? country,
    String? contentLanguage,
    String? comment,
    required CreatorStatus status,
    required bool isEmailConfirmed,
    DateTime? appliedAt,
    required List<CreatorPlatformEntry> platforms,
    required List<String> tags,
    required List<CreatorPublication> publications,
  }) = _AdminCreator;
}

@Freezed(fromJson: false, toJson: false)
abstract class TagFunnel with _$TagFunnel {
  const factory TagFunnel({
    required String tag,
    required int clicks,
    required int subscriptions,
  }) = _TagFunnel;
}

@Freezed(fromJson: false, toJson: false)
abstract class CreatorFunnelRow with _$CreatorFunnelRow {
  const factory CreatorFunnelRow({
    int? influencerId,
    String? nickname,
    required int clicks,
    required int subscriptions,
    required int pledges,
    required int pledgedCents,
    double? clickToPledgePercent,
    required List<CreatorActivityFlag> flags,
    required List<TagFunnel> tags,
  }) = _CreatorFunnelRow;
}

@Freezed(fromJson: false, toJson: false)
abstract class KickstarterTagResult with _$KickstarterTagResult {
  const factory KickstarterTagResult({
    required String tag,
    required int pledges,
    required int amountCents,
    @Default(0) int droppedPledges,
    @Default(0) int droppedCents,
    @Default(0) int minTierPledges,
    @Default(0) int minTierCents,
  }) = _KickstarterTagResult;
}

@Freezed(fromJson: false, toJson: false)
abstract class CreatorShare with _$CreatorShare {
  const factory CreatorShare({
    required int influencerId,
    String? nickname,
    required int basisCents,
    required int shareCents,
    required bool isEligible,
    required bool isBelowThreshold,
  }) = _CreatorShare;
}

@Freezed(fromJson: false, toJson: false)
abstract class CreatorPool with _$CreatorPool {
  const factory CreatorPool({
    required int poolCents,
    required int totalBasisCents,
    required int remainderCents,
    required List<CreatorShare> shares,
  }) = _CreatorPool;
}

@Freezed(fromJson: false, toJson: false)
abstract class CreatorPayout with _$CreatorPayout {
  const factory CreatorPayout({
    required int id,
    required int influencerId,
    String? nickname,
    required int amountCents,
    required CreatorPayoutStatus status,
    String? paidOn,
    String? method,
    String? comment,
  }) = _CreatorPayout;
}

/// The campaign as the admin types it in; Kickstarter has no API to read.
@Freezed(fromJson: false, toJson: false)
abstract class KickstarterCampaign with _$KickstarterCampaign {
  const factory KickstarterCampaign({
    required KickstarterCampaignStatus status,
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
  }) = _KickstarterCampaign;
}

@Freezed(fromJson: false, toJson: false)
abstract class KickstarterFaqItem with _$KickstarterFaqItem {
  const factory KickstarterFaqItem({
    required String question,
    required String answer,
  }) = _KickstarterFaqItem;
}

/// A reward tier as the landing previews it; an unknown price or date is the
/// literal `[TBD]` the admin wrote.
@Freezed(fromJson: false, toJson: false)
abstract class KickstarterTier with _$KickstarterTier {
  const factory KickstarterTier({
    required String name,
    required String description,
    required String price,
    required String delivery,
  }) = _KickstarterTier;
}

@Freezed(fromJson: false, toJson: false)
abstract class KickstarterPoll with _$KickstarterPoll {
  const factory KickstarterPoll({
    required String question,
    required List<String> options,
    required List<int> counts,
    required bool isOpen,
    int? myChoice,
  }) = _KickstarterPoll;
}

/// The landing in one read (EG-876).
@Freezed(fromJson: false, toJson: false)
abstract class KickstarterLanding with _$KickstarterLanding {
  const factory KickstarterLanding({
    required KickstarterCampaign campaign,
    int? subscriberCount,
    required List<KickstarterFaqItem> faq,
    required List<KickstarterTier> tiers,
    KickstarterPoll? poll,
  }) = _KickstarterLanding;
}

/// The landing's editable text, as the admin writes it.
@Freezed(fromJson: false, toJson: false)
abstract class KickstarterContent with _$KickstarterContent {
  const factory KickstarterContent({
    String? faqText,
    String? tiersText,
    String? pollQuestion,
    String? pollOptionsText,
    @Default(false) bool isPollOpen,
  }) = _KickstarterContent;
}

/// A backer badge: its label and the icon key the client draws (EG-877).
@Freezed(fromJson: false, toJson: false)
abstract class BackerBadgeInfo with _$BackerBadgeInfo {
  const factory BackerBadgeInfo({
    required String label,
    required String icon,
    required String tier,
  }) = _BackerBadgeInfo;
}

/// The signed-in account's own backer status.
@Freezed(fromJson: false, toJson: false)
abstract class MyBacker with _$MyBacker {
  const factory MyBacker({
    required bool isLinked,
    required bool isActive,
    String? tier,
    BackerBadgeInfo? badge,
    required bool showPublicly,
    String? publicName,
  }) = _MyBacker;
}

/// One name on the public wall: never an email or an amount.
@Freezed(fromJson: false, toJson: false)
abstract class BackerWallEntry with _$BackerWallEntry {
  const factory BackerWallEntry({
    required String name,
    required String badgeLabel,
    required String badgeIcon,
    String? profileNickname,
  }) = _BackerWallEntry;
}

@Freezed(fromJson: false, toJson: false)
abstract class BackerWall with _$BackerWall {
  const factory BackerWall({
    required List<BackerWallEntry> entries,
    required int total,
    required int page,
    required int pageSize,
  }) = _BackerWall;
}

@Freezed(fromJson: false, toJson: false)
abstract class AdminBacker with _$AdminBacker {
  const factory AdminBacker({
    required String email,
    required String name,
    required String tier,
    required int amountCents,
    required String pledgeStatus,
    required bool isActive,
    int? linkedUserId,
    required bool showPublicly,
  }) = _AdminBacker;
}

@Freezed(fromJson: false, toJson: false)
abstract class BackerBadgeTierEntry with _$BackerBadgeTierEntry {
  const factory BackerBadgeTierEntry({
    required String tier,
    required String label,
    required String icon,
    required int rank,
  }) = _BackerBadgeTierEntry;
}
