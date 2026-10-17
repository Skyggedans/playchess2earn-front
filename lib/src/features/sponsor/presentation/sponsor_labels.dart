import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// What a brand's status is called, and what it means for its owner.
///
/// Localised here rather than on the enum: the enum is domain, and a domain
/// type that reaches for a `BuildContext` has stopped being one.
String statusLabel(BuildContext context, SponsorStatus status) {
  final t = context.t.sponsor.brand.status;

  return switch (status) {
    .draft => t.draft,
    .pendingReview => t.pendingReview,
    .verified => t.verified,
    .restricted => t.restricted,
    .rejected => t.rejected,
    .closed => t.closed,
    .unknown => t.unknown,
  };
}

/// The sentence under the status chip. Null for a status with nothing to add.
String? statusHint(BuildContext context, SponsorStatus status) {
  final t = context.t.sponsor.brand.statusHint;

  return switch (status) {
    .draft => t.draft,
    .pendingReview => t.pendingReview,
    .verified => t.verified,
    .restricted => t.restricted,
    .rejected => t.rejected,
    .closed => t.closed,
    .unknown => null,
  };
}

Color statusTone(SponsorStatus status) => switch (status) {
  .verified => Palette.green,
  .pendingReview => Palette.yellow,
  .restricted || .rejected => Palette.red,
  .draft || .closed || .unknown => Palette.inkFaint,
};

String roleLabel(BuildContext context, SponsorRole role) {
  final t = context.t.sponsor.brand.members;

  return switch (role) {
    .owner => t.roleOwner,
    .manager => t.roleManager,
    .finance => t.roleFinance,
    .analyst => t.roleAnalyst,
    .unknown => t.roleUnknown,
  };
}

/// The line under the person on a brand's public page — a sentence, where
/// [roleLabel] is a word in the members list.
String personRolePhrase(BuildContext context, SponsorRole role) {
  final t = context.t.sponsor.person;

  return switch (role) {
    .owner => t.roleOwner,
    .finance => t.roleFinance,
    .manager => t.roleManager,
    .analyst => t.roleAnalyst,
    .unknown => t.roleUnknown,
  };
}

/// What a line of the money statement says happened.
String statementKindLabel(BuildContext context, SponsorStatementKind kind) {
  final t = context.t.sponsor.brand.statement.kind;

  return switch (kind) {
    .campaignReserved => t.campaignReserved,
    .campaignReleased => t.campaignReleased,
    .missionPaid => t.missionPaid,
    .feeCharged => t.feeCharged,
    .boostEscrowed => t.boostEscrowed,
    .boostReleased => t.boostReleased,
    .boostPaid => t.boostPaid,
    .unknown => t.unknown,
  };
}

/// What a campaign's status is called. Shared by the list row and the detail
/// header, so the two cannot drift.
String campaignStatusLabel(BuildContext context, SponsorCampaignStatus status) {
  final t = context.t.sponsor.brand.campaigns.status;

  return switch (status) {
    .draft => t.draft,
    .live => t.live,
    .completed => t.completed,
    .cancelled => t.cancelled,
    .unknown => t.unknown,
  };
}

Color campaignStatusTone(SponsorCampaignStatus status) => switch (status) {
  .draft => Palette.inkDim,
  .live => Palette.green,
  .completed => Palette.yellow,
  .cancelled || .unknown => Palette.inkFaint,
};

/// Why an action is unavailable, in the client's own words.
///
/// [event] names the tournament holding a close up, when the screen knows it —
/// "still running" is a worse sentence than "still running: Nordwing Weekly".
///
/// [minimum] is the package's smallest budget, the one place a figure joins
/// the [CampaignBlocker.belowPackageMinimum] sentence. Without it the sentence
/// still says what to do, just not by how much.
String blockerLabel(
  BuildContext context,
  CampaignBlocker blocker, {
  String? event,
  double? minimum,
}) {
  final t = context.t.sponsor.brand.campaigns.blocked;

  return switch (blocker) {
    .notDraft => t.notDraft,
    .brandCannotSpend => t.brandCannotSpend,
    .noBudget => t.noBudget,
    .budgetAboveMax => t.budgetAboveMax,
    .belowPackageMinimum =>
      minimum == null
          ? t.belowPackageMinimum
          : t.belowPackageMinimumFigure(min: formatSponsorMoney(minimum)),
    .youthMoneyMission => t.youthMoneyMission,
    .eventsAlreadyRun => t.eventsAlreadyRun,
    .noBillingMember => t.noBillingMember,
    .feeNotCovered => t.feeNotCovered,
    .quizNotReviewed => t.quizNotReviewed,
    .alreadyClosed => t.alreadyClosed,
    .eventsStillRunning =>
      event == null
          ? t.eventsStillRunning
          : t.eventsStillRunningNamed(event: event),
    .unknown => t.unknown,
  };
}

/// What a person agreed to let a brand do, in a word. Null for a purpose this
/// build predates, which has no heading to sit under.
String? consentPurposeLabel(
  BuildContext context,
  SponsorConsentPurpose purpose,
) {
  final t = context.t.sponsor.consentPurpose;

  return switch (purpose) {
    .newsletter => t.newsletter,
    .winnerBadge => t.winnerBadge,
    .nameInMedia => t.nameInMedia,
    .unknown => null,
  };
}

/// The name of one of a campaign's five gates. Null for a number there is no
/// gate for.
String? checkGateLabel(BuildContext context, int gate) {
  final t = context.t.sponsor.brand.checks.gate;

  return switch (gate) {
    1 => t.category,
    2 => t.eventClass,
    3 => t.integrity,
    4 => t.consent,
    5 => t.money,
    _ => null,
  };
}

String checkStatusLabel(BuildContext context, CampaignCheckStatus status) {
  final t = context.t.sponsor.brand.checks.status;

  return switch (status) {
    .pass => t.pass,
    .warn => t.warn,
    .block => t.block,
    .unknown => '',
  };
}

Color checkStatusTone(CampaignCheckStatus status) => switch (status) {
  .pass => Palette.green,
  .warn => Palette.yellow,
  .block => Palette.red,
  .unknown => Palette.inkFaint,
};

/// The sentence for one code. Null for a code this build predates: a guessed
/// sentence about a gate is worse than a gate missing from a list of five.
///
/// The hold is released when the campaign closes, so the escrow line depends on
/// where the campaign is: it was held since launch, or it has been settled.
String? checkSentence(
  BuildContext context,
  CampaignCheckCode code,
  SponsorCampaignStatus campaign,
) {
  final t = context.t.sponsor.brand.checks.code;

  return switch (code) {
    .categoryAllowed => t.categoryAllowed,
    .categoryRestricted => t.categoryRestricted,
    .categoryBlocked => t.categoryBlocked,
    .eventClassOk => t.eventClassOk,
    .youthMoneyMission => t.youthMoneyMission,
    .youthCategory => t.youthCategory,
    .integrityOk => t.integrityOk,
    .winnersOptIn => t.winnersOptIn,
    .escrowCovered => t.escrowCovered,
    .escrowHeld => campaign.isTerminal ? t.escrowSettled : t.escrowHeld,
    .boostsNotCovered => t.boostsNotCovered,
    .moneyOff => t.moneyOff,
    .feeNotCovered => t.feeNotCovered,
    .noBillingMember => t.noBillingMember,
    .unknown => null,
  };
}
