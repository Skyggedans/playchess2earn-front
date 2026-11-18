import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/event_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

part 'sponsor.freezed.dart';

/// A brand, as its public page draws it.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorProfile with _$SponsorProfile {
  const factory SponsorProfile({
    required String slug,
    required String name,
    String? about,
    String? logoUrl,

    /// `#rrggbb`, or null when the brand has not chosen one.
    String? accent,

    /// Verified **by us**, by hand. There is no KYB provider behind this.
    required bool isVerified,

    /// The industry, already humanised — "Aviation · travel".
    required String categoryLabel,

    /// Dates from the first event the brand actually funded, not from the day
    /// it registered.
    DateTime? sponsorSince,
    required SponsorCompany company,
    SponsorPerk? perk,
    required SponsorStats stats,
    @Default(<SponsorEvent>[]) List<SponsorEvent> live,
    @Default(<SponsorEvent>[]) List<SponsorEvent> upcoming,
    @Default(<SponsorEvent>[]) List<SponsorEvent> past,
    @Default(0) int totalTournaments,

    /// The member who runs the brand's events. Null before anybody is billing.
    SponsorPerson? person,
  }) = _SponsorPage;

  const SponsorProfile._();

  /// Whether there is anything at all to show under "tournaments".
  bool get hasEvents =>
      live.isNotEmpty || upcoming.isNotEmpty || past.isNotEmpty;
}

/// The company facts card.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorCompany with _$SponsorCompany {
  const factory SponsorCompany({
    String? legalName,
    required String industry,
    String? headquarters,
    String? website,
    required bool isVerified,
  }) = _SponsorCompany;
}

/// The player perk.
///
/// There is no redemption count here and there will not be one: redemption
/// happens at the merchant and the platform cannot observe it. What gets
/// counted is copies of the code.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPerk with _$SponsorPerk {
  const factory SponsorPerk({
    required String code,
    String? description,
    DateTime? validUntil,
  }) = _SponsorPerk;
}

/// The four headline numbers, every one of them exact.
///
/// No impressions and no click-through rate: nothing counts a render, so the
/// denominator for a rate does not exist. [playersReached] is what stands in
/// their place, and it is a count of real distinct entrants.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorStats with _$SponsorStats {
  const factory SponsorStats({
    /// Contribution that actually reached a winner — not what was promised.
    @Default(0) double addedToPrizePools,
    @Default(0) int tournamentsSponsored,
    @Default(0) int playersReached,
    @Default(0) double biggestPrizePool,
  }) = _SponsorStats;
}

/// One of the brand's events.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorEvent with _$SponsorEvent {
  const factory SponsorEvent({
    required String id,
    required String name,
    required String slug,
    required GameSpeedClass speed,
    required int timeBaseMs,
    required int timeIncrementMs,
    required DateTime startsAt,
    @Default(SponsorEventStatus.unknown) SponsorEventStatus status,
    @Default(0) int players,
    @Default(0) double pool,
    @Default(0) double sponsorBoost,

    /// Set only once somebody has actually won it.
    String? winnerNickname,

    /// The winner's picture, when the winner has one.
    String? winnerAvatarUrl,

    /// When the arena closes. Null only from a server that predates it.
    DateTime? endsAt,

    /// Casual, rated or youth. Unknown from a server that predates it, which
    /// draws no chip.
    @Default(EventClass.unknown) EventClass eventClass,
  }) = _SponsorEvent;
}

/// The person behind the brand: whoever's balance carries its money.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPerson with _$SponsorPerson {
  const factory SponsorPerson({
    /// What a conversation is opened with. Null from a server that predates it.
    int? userId,
    required String nickname,

    /// Their first and last name, when they have given one.
    String? name,
    String? avatarUrl,
    required SponsorRole role,

    /// Whether anybody may message them, rather than only their friends. The
    /// page offers "Message" only then: a stranger's attempt would be refused.
    @Default(false) bool acceptsMessages,
  }) = _SponsorPerson;
}

/// One row of the public brand directory.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorListing with _$SponsorListing {
  const factory SponsorListing({
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    required String categoryLabel,
  }) = _SponsorListing;
}

/// One partnership tier.
///
/// [isSelfServe] is what the page branches on. A tier whose features are not
/// built cannot offer a purchase, so it says "Talk to us" instead of "Start
/// now" — and the server decides which is which, so the two cannot disagree
/// the day a feature ships.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPackage with _$SponsorPackage {
  const factory SponsorPackage({
    required String id,
    required String name,

    /// Null means "Custom" — priced in a conversation.
    double? fromUsd,

    /// "event", "month", or null when there is no unit to price by.
    String? per,
    @Default(false) bool isFeatured,
    @Default(false) bool isSelfServe,
    @Default(<String>[]) List<String> features,

    /// The floor for prize boosts plus missions. Null: no floor.
    double? minBudget,

    /// How long a campaign under this package runs. Null: until its last
    /// event settles.
    int? periodDays,
  }) = _SponsorPackage;
}

/// One surface a brand can appear on, and the server's word on whether it is
/// built.
///
/// Only the id and the flag travel: title, body and preview art are this
/// client's, keyed by [id], so an id this build has no words for is skipped
/// rather than drawn blank. [isLive] is the server's claim, not the client's
/// guess — the same reasoning as [SponsorPackage.isSelfServe].
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPlacement with _$SponsorPlacement {
  const factory SponsorPlacement({
    required String id,
    @Default(false) bool isLive,
  }) = _SponsorPlacement;
}

/// What one event's missions have paid, for the line on its tournament page.
///
/// Event-scoped missions only; [players] is a lifetime distinct headcount, so
/// it never goes down when the day turns over.
@Freezed(toJson: false, fromJson: false)
abstract class MissionPayoutSummary with _$MissionPayoutSummary {
  const factory MissionPayoutSummary({
    required int claimedToday,
    required double paidToday,
    required double paidTotal,
    required int players,
    @Default(false) bool isClosed,
  }) = _MissionPayoutSummary;
}

/// A brand the viewer acts for, as the picker draws it.
@Freezed(toJson: false, fromJson: false)
abstract class BrandSummary with _$BrandSummary {
  const factory BrandSummary({
    /// A create request names a brand by id, so the picker has to carry it.
    required int id,
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    required SponsorStatus status,
    required SponsorRole myRole,

    /// Status and category agreeing. The wizard shows a brand that cannot spend
    /// rather than hiding it — "waiting on review" is a more useful answer than
    /// an empty list.
    required bool canSpend,
  }) = _BrandSummary;
}

/// The private brand profile.
@Freezed(toJson: false, fromJson: false)
abstract class Brand with _$Brand {
  const factory Brand({
    required int id,
    required String slug,
    required String name,
    String? legalName,
    String? about,
    required String category,
    required String categoryLabel,

    /// The one compliance gate that ships. Anything but `allowed` means a human
    /// has to look before the brand is carried.
    required SponsorCategoryPolicy categoryPolicy,
    required SponsorStatus status,
    String? logoUrl,
    String? accent,
    String? website,
    String? headquarters,
    String? perkCode,
    String? perkDescription,
    DateTime? perkValidUntil,
    DateTime? verifiedAt,
    DateTime? sponsorSince,
    required bool canSpend,
    required SponsorRole myRole,
    @Default(<BrandMember>[]) List<BrandMember> members,
  }) = _Brand;

  const Brand._();

  /// The member whose own balance carries the brand's escrow.
  BrandMember? get billingMember {
    for (final member in members) {
      if (member.isBilling) return member;
    }

    return null;
  }
}

/// One member of a brand's team.
@Freezed(toJson: false, fromJson: false)
abstract class BrandMember with _$BrandMember {
  const factory BrandMember({
    required int userId,
    required String nickname,
    String? avatarUrl,
    required SponsorRole role,
    required bool isBilling,
    DateTime? acceptedAt,
  }) = _BrandMember;
}

/// What a brand's money is doing.
///
/// There is no standing company pool, and the naming says so: escrow sits on
/// [heldBy]'s own balance, because `MoneyService` knows only users and a second
/// custody ledger for brands would stop the platform having one answer to "how
/// much do we hold".
@Freezed(toJson: false, fromJson: false)
abstract class BrandBudget with _$BrandBudget {
  const factory BrandBudget({
    /// Committed to events that have not settled yet.
    @Default(0) double reserved,

    /// Reached a winner.
    @Default(0) double spent,

    /// Came back — unfilled places and cancelled events.
    @Default(0) double refunded,

    /// The billing member's nickname. Null before anybody holds it.
    String? heldBy,

    /// Whether brand money is switched on at all right now.
    @Default(false) bool isMoneyEnabled,
    @Default(0) double maxEventBoost,
    @Default(0) double minEventBoost,
  }) = _BrandBudget;
}

/// What a brand actually got, counted rather than estimated.
///
/// Every figure is a count of a discrete event that happened. Impressions and
/// clicks are the sponsor beacon's (EG-785), one per viewer per placement per
/// repeat window; until the first impression there is no rate, and
/// [reasonNoRate] is the server's own sentence saying so.
@Freezed(toJson: false, fromJson: false)
abstract class BrandDashboard with _$BrandDashboard {
  const factory BrandDashboard({
    /// Deduplicated per device per day. Inflatable, and gates nothing.
    @Default(0) int pageOpens,

    /// Copies of the promo code. Never redemptions — those happen elsewhere.
    @Default(0) int perkCopies,

    /// Distinct people who played one of the brand's events. Exact.
    @Default(0) int playersReached,

    /// Every entry; the same person in three events counts three times.
    @Default(0) int tournamentJoins,
    @Default(0) int tournamentsFunded,
    @Default(0) double spent,

    /// Spend divided by distinct entrants. Null until either is non-zero — a
    /// cost per player of zero reads as "free", not as "nothing yet".
    double? costPerPlayer,

    /// Page opens per day for the last seven days, oldest first.
    @Default(<int>[]) List<int> dailyOpens,
    @Default('') String reasonNoRate,

    /// Times one of the brand's placements was drawn. Null from a server that
    /// does not count them.
    int? impressions,

    /// Times a viewer followed one of those placements to the brand.
    int? clicks,

    /// [clicks] over [impressions] as a fraction — 0.031 is 3.1%. Null before
    /// the first impression, or from a server that does not count them.
    double? clickThroughRate,
  }) = _BrandDashboard;
}

/// A run of sponsorship: what the brand promised, and what became of it.
///
/// The four money figures travel separately rather than netted into one, for
/// the reason the backend entity gives — a brand reconciles against what it
/// promised, what it has committed, what reached a winner and what came back,
/// and one number answers none of those.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorCampaign with _$SponsorCampaign {
  const factory SponsorCampaign({
    required int id,
    required String name,
    required SponsorCampaignStatus status,
    @Default(0) double prizeBoostBudget,

    /// Set aside for missions, on top of the prize boosts.
    @Default(0) double missionBudget,
    @Default(0) double committedMissions,
    @Default(0) double committedBoost,
    @Default(0) double spentBoost,
    @Default(0) double refundedBoost,

    /// Budget minus what is already committed. Never negative.
    @Default(0) double remainingBudget,

    /// The platform's fee on the budget, held while the campaign runs.
    @Default(0) double feeAmount,
    DateTime? fundedAt,
    DateTime? settledAt,

    /// The package this campaign was opened under, fixed at create. Null for
    /// a campaign opened without one.
    String? packageId,

    /// When the term ends. Set at launch, and only for a package with a term.
    DateTime? endsAt,

    /// Whether an event may be attached right now: live and inside the term.
    @Default(false) bool takesEvents,

    /// Empty on the list endpoint; filled on the detail one.
    @Default(<SponsorCampaignEvent>[]) List<SponsorCampaignEvent> events,

    /// Why Launch is unavailable. Empty means it is available. Detail only.
    @Default(<CampaignBlocker>[]) List<CampaignBlocker> launchBlockers,

    /// The same, for Close.
    @Default(<CampaignBlocker>[]) List<CampaignBlocker> closeBlockers,

    /// The events holding Close up, so the screen can name them.
    @Default(<String>[]) List<String> blockingTournamentIds,

    /// One verdict per gate, in gate order. Detail only; empty elsewhere.
    @Default(<CampaignCheck>[]) List<CampaignCheck> checks,
  }) = _SponsorCampaign;
}

/// One gate's verdict on a campaign.
@Freezed(toJson: false, fromJson: false)
abstract class CampaignCheck with _$CampaignCheck {
  const factory CampaignCheck({
    required int gate,
    @Default(CampaignCheckStatus.unknown) CampaignCheckStatus status,
    @Default(CampaignCheckCode.unknown) CampaignCheckCode code,
  }) = _CampaignCheck;
}

@Freezed(toJson: false, fromJson: false)
abstract class SponsorCampaignEvent with _$SponsorCampaignEvent {
  const factory SponsorCampaignEvent({
    required String tournamentId,
    @Default(0) double boost,
    @Default(0) double paidAmount,
    @Default(0) double refundedAmount,
    @Default(false) bool isSettled,

    /// The tournament itself. Null when its row is gone — the money above is
    /// still true and is still worth showing.
    SponsorEvent? tournament,
  }) = _SponsorCampaignEvent;
}

/// One of the brand's upcoming events, offered to a campaign.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorAvailableEvent with _$SponsorAvailableEvent {
  const factory SponsorAvailableEvent({
    required SponsorEvent tournament,

    /// Why it cannot be added. Null means it can.
    SponsorEventBlockedReason? blockedReason,
  }) = _SponsorAvailableEvent;
}

/// One mission a brand bought, as its own dashboard shows it.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorMission with _$SponsorMission {
  const factory SponsorMission({
    required int id,
    required MissionTemplateKind template,
    required MissionStatus status,
    @Default(MissionRewardKind.cash) MissionRewardKind rewardType,
    @Default('') String category,
    @Default('') String integrity,
    String? tournamentId,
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

    /// How many players reached the bar, and how many collected.
    @Default(0) int claimsReached,
    @Default(0) int claimsPaid,

    /// Where the quiz behind a quiz mission stands with a reviewer; null for
    /// every other kind of mission, so the cabinet row needs no extra call.
    SponsorQuizStatus? quizStatus,
  }) = _SponsorMission;
}

/// A template on offer, and whether this deployment can measure it.
@Freezed(toJson: false, fromJson: false)
abstract class MissionTemplateOption with _$MissionTemplateOption {
  const factory MissionTemplateOption({
    required MissionTemplateKind template,
    @Default('') String category,
    @Default('') String integrity,
    @Default(false) bool isEventScoped,
    @Default(1) int defaultThreshold,
    @Default(false) bool isThresholdSettable,
    @Default(false) bool isAvailable,

    /// Buying it means pasting in the brand's own codes rather than setting a
    /// money budget — a different purchase, so a different form.
    @Default(false) bool paysCode,

    /// What the brand writes for it waits for a human before it runs.
    @Default(false) bool needsReview,

    /// What the mission listens for, as the server names it
    /// (`TOURNAMENT_FINISHED`).
    @Default('') String trigger,

    /// `CASH` or `PROMO_CODE`.
    @Default('') String reward,

    /// How many times one player can be paid for it.
    @Default(1) int capPerPlayer,
  }) = _MissionTemplateOption;
}

/// One player's standing on one mission.
@Freezed(toJson: false, fromJson: false)
abstract class MissionClaim with _$MissionClaim {
  const factory MissionClaim({
    required int claimId,
    required int missionId,
    required MissionTemplateKind template,
    required MissionClaimState state,
    @Default(MissionRewardKind.cash) MissionRewardKind rewardType,
    @Default('') String category,
    String? tournamentId,
    @Default(0) int progress,
    @Default(1) int threshold,
    @Default(0) double rewardAmount,

    /// What is left in the mission's fund, for the card's escrow meter.
    @Default(0) double fundLeft,
    @Default(0) double fundTotal,

    /// True when the mission ran out before this player could collect.
    @Default(false) bool isExhausted,

    /// The code this player was handed, once they have collected it.
    String? rewardCode,

    /// Whether collecting this one means answering a quiz first.
    @Default(false) bool needsQuiz,

    /// Whether collecting this one means agreeing to something first.
    @Default(false) bool needsConsent,

    /// True only when this claim's payout moved money to the player or handed
    /// them a code. The server computes it at the claim, so only the claim
    /// answer and the PAID push carry it; a brand whose money is off pays
    /// nothing, and the card must not say it did.
    @Default(false) bool credited,
  }) = _MissionClaim;
}

/// One thing that happened to a mission the player holds.
///
/// [claim] is the player's own claim after the change and is absent on a fund
/// frame, which concerns every holder of the mission rather than one claim.
@Freezed(toJson: false, fromJson: false)
abstract class MissionPush with _$MissionPush {
  const factory MissionPush({
    required MissionPushKind kind,
    required int missionId,
    MissionClaim? claim,
    @Default(0) double fundLeft,
    @Default(0) double fundTotal,
    @Default(false) bool isExhausted,

    /// The campaign closed: this mission's unpaid claims just expired.
    @Default(false) bool isEnded,
  }) = _MissionPush;
}

/// A quiz as the brand composing it sees it — answer key and all.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorQuiz with _$SponsorQuiz {
  const factory SponsorQuiz({
    required int missionId,
    required SponsorQuizStatus status,
    @Default('') String title,
    @Default(1) int passScore,

    /// False once it is with a reviewer or live: editing it would change what
    /// was read, so an edit sends it back to the start instead.
    @Default(false) bool isEditable,

    /// Why a reviewer sent it back, when they did.
    String? reviewNote,
    @Default(<SponsorQuizQuestion>[]) List<SponsorQuizQuestion> questions,

    /// How many of the brand's codes are still in the pool.
    @Default(0) int codesLeft,
    @Default(0) int codesTotal,

    /// Whose quiz it is. Filled only on the reviewers' queue, where a quiz has
    /// to say which brand wrote it; null everywhere else.
    String? brandSlug,
    String? brandName,
  }) = _SponsorQuiz;
}

/// One question.
///
/// [correctIndex] is null on everything a player receives: a quiz that shipped
/// its own answer key is one anybody passes with the network tab open, and the
/// reward behind it is real money.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorQuizQuestion with _$SponsorQuizQuestion {
  const factory SponsorQuizQuestion({
    @Default('') String prompt,
    @Default(<String>[]) List<String> options,
    int? correctIndex,
  }) = _SponsorQuizQuestion;
}

/// The quiz as a player is served it.
@Freezed(toJson: false, fromJson: false)
abstract class QuizAttempt with _$QuizAttempt {
  const factory QuizAttempt({
    required int missionId,
    @Default('') String title,
    @Default(1) int passScore,
    @Default(<SponsorQuizQuestion>[]) List<SponsorQuizQuestion> questions,
  }) = _QuizAttempt;
}

/// How an attempt went.
///
/// How many were right, never which — naming the miss would let somebody
/// brute-force the quiz one question at a time.
@Freezed(toJson: false, fromJson: false)
abstract class QuizResult with _$QuizResult {
  const factory QuizResult({
    @Default(false) bool passed,
    @Default(0) int correct,
    @Default(1) int passScore,
  }) = _QuizResult;
}

/// What a brand is asking for, in the words a player would agree to.
@Freezed(toJson: false, fromJson: false)
abstract class ConsentOffer with _$ConsentOffer {
  const factory ConsentOffer({
    required int missionId,
    @Default('') String sponsorName,
    @Default('') String purpose,

    /// The exact fields that leave, enumerated. Never "marketing".
    @Default('') String shares,

    /// The wording itself, which is also what gets stored on the record.
    @Default('') String text,
    @Default('') String textVersion,
    @Default(false) bool isGranted,
  }) = _ConsentOffer;
}

/// One consent on record.
///
/// A withdrawn one keeps its row and its wording: deleting it would destroy
/// the evidence that consent was ever given, which is the opposite of what a
/// record is for.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorConsent with _$SponsorConsent {
  const factory SponsorConsent({
    required int id,
    String? sponsorSlug,
    String? sponsorName,
    @Default('') String purpose,
    @Default('') String shares,
    @Default('') String text,
    @Default('') String textVersion,
    DateTime? grantedAt,
    DateTime? withdrawnAt,

    /// Who agreed. Filled only on a brand's own list.
    String? nickname,

    /// The campaign whose event the agreement was made for, when there was one.
    int? campaignId,
  }) = _SponsorConsent;
}

/// A brand asking a winner, after the event, whether it may name them.
///
/// One per purpose. The wording is the server's, because that exact text is
/// what the record stores.
@Freezed(toJson: false, fromJson: false)
abstract class MediaConsentOffer with _$MediaConsentOffer {
  const factory MediaConsentOffer({
    required int campaignId,
    @Default('') String sponsorSlug,
    @Default('') String sponsorName,
    required String tournamentId,
    @Default(0) int place,
    @Default(SponsorConsentPurpose.unknown) SponsorConsentPurpose purpose,

    /// The exact fields that leave, enumerated.
    @Default('') String shares,
    @Default('') String text,
    @Default('') String textVersion,
    @Default(false) bool isGranted,

    /// The active consent, when [isGranted]; what Withdraw deletes.
    int? consentId,
    DateTime? grantedAt,
  }) = _MediaConsentOffer;
}

/// A brand waiting in the reviewers' queue.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorPendingBrand with _$SponsorPendingBrand {
  const factory SponsorPendingBrand({
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    String? website,
    @Default('') String categoryLabel,

    /// When the brand was sent for review; null when the server has no record.
    DateTime? submittedAt,
    @Default(0) int members,
  }) = _SponsorPendingBrand;
}

/// One line of a brand's money statement: a single move on the payer's balance.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorStatementRow with _$SponsorStatementRow {
  const factory SponsorStatementRow({
    /// The ledger row's own id — what makes two identical movements two rows.
    required int id,
    required DateTime at,
    required SponsorStatementKind kind,

    /// Signed: negative went out of the payer's available balance.
    required double amount,
    int? campaignId,
    String? campaignName,
    String? tournamentId,
    String? tournamentName,

    /// The nickname of the account the row moved.
    @Default('') String payer,

    /// The payer also put their own money on this event.
    @Default(false) bool isMixed,
  }) = _SponsorStatementRow;
}

/// One page of the statement, newest first.
///
/// [nextCursor] is the opaque token the server issues for the page after this
/// one, and null when there is none. It is never built here: a row's [at] is
/// milliseconds and the ledger keeps microseconds, so a cursor made from a row
/// would land just before it and show it twice (EG-633).
@Freezed(toJson: false, fromJson: false)
abstract class SponsorStatementPage with _$SponsorStatementPage {
  const factory SponsorStatementPage({
    @Default(<SponsorStatementRow>[]) List<SponsorStatementRow> items,
    @Default(false) bool hasMore,
    String? nextCursor,
  }) = _SponsorStatementPage;
}

/// A statement download: the file, and whether the server stopped short.
///
/// [isTruncated] comes off the response's own header rather than out of the
/// text, so the notice the viewer gets does not depend on parsing a file that
/// is for a spreadsheet to read.
@Freezed(toJson: false, fromJson: false)
abstract class BrandStatementCsv with _$BrandStatementCsv {
  const factory BrandStatementCsv({
    @Default('') String text,
    @Default(false) bool isTruncated,
  }) = _BrandStatementCsv;
}

/// One impression or click of one brand's placement (EG-785).
///
/// Value-equal on purpose: the beacon's repeat filter is keyed on the whole of
/// it, so two impressions of the same placement are one and an impression and
/// a click are two.
@Freezed(toJson: false, fromJson: false)
abstract class SponsorBeaconEvent with _$SponsorBeaconEvent {
  const factory SponsorBeaconEvent({
    /// The brand's slug.
    required String brand,
    required SponsorBeaconPlacement placement,
    required SponsorBeaconKind kind,
  }) = _SponsorBeaconEvent;
}
