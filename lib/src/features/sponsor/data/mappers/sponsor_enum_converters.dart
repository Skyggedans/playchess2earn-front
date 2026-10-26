import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/sponsor/data/models/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// Top-level so the converter list can stay `const`.
///
/// An unrecognised value degrades rather than throwing: the server growing a
/// category or a status must not blank a brand's whole page for a client that
/// has not shipped yet.
GameSpeedClass speedFromModel(SponsorModelSpeed source) => switch (source) {
  .BULLET => .bullet,
  .BLITZ => .blitz,
  .RAPID => .rapid,
  .CLASSICAL => .classical,
  // Nothing sensible to guess, and the row still has to draw. Blitz is the
  // commonest bucket by a wide margin, and the time control is printed beside
  // it anyway, so a wrong label here is visibly contradicted rather than
  // believed.
  .UNKNOWN => .blitz,
};

SponsorCategoryPolicy categoryPolicyFromModel(
  SponsorModelCategoryPolicy source,
) => switch (source) {
  .ALLOWED => .allowed,
  .RESTRICTED => .restricted,
  .BLOCKED => .blocked,
  .UNKNOWN => .unknown,
};

SponsorStatus statusFromModel(SponsorModelStatus source) => switch (source) {
  .DRAFT => .draft,
  .PENDING_REVIEW => .pendingReview,
  .VERIFIED => .verified,
  .RESTRICTED => .restricted,
  .REJECTED => .rejected,
  .CLOSED => .closed,
  .UNKNOWN => .unknown,
};

SponsorRole roleFromModel(SponsorModelRole source) => switch (source) {
  .OWNER => .owner,
  .MANAGER => .manager,
  .FINANCE => .finance,
  .ANALYST => .analyst,
  .UNKNOWN => .unknown,
};

/// The word the server's `SponsorRole` goes by.
///
/// [SponsorRole.unknown] is a role this build could not read, never one it may
/// send; it is refused here rather than posted as a word the server would turn
/// into a 400.
String roleToWire(SponsorRole role) => switch (role) {
  .owner => 'OWNER',
  .manager => 'MANAGER',
  .finance => 'FINANCE',
  .analyst => 'ANALYST',
  .unknown => throw ArgumentError.value(role, 'role', 'cannot be sent'),
};

SponsorCampaignStatus campaignStatusFromModel(
  SponsorModelCampaignStatus source,
) => switch (source) {
  .DRAFT => .draft,
  .LIVE => .live,
  .COMPLETED => .completed,
  .CANCELLED => .cancelled,
  .UNKNOWN => .unknown,
};

SponsorEventStatus eventStatusFromModel(SponsorModelEventStatus source) =>
    switch (source) {
      .SCHEDULED => .scheduled,
      .RUNNING => .running,
      .FINISHING => .finishing,
      .COMPLETED => .completed,
      .CANCELED => .canceled,
      .UNKNOWN => .unknown,
    };

/// The wire sends blocker names; anything this build does not know becomes
/// [CampaignBlocker.unknown], which the screen renders as a plain "not right
/// now" rather than pretending the action is available.
CampaignBlocker blockerFromName(String source) => switch (source) {
  'NOT_DRAFT' => .notDraft,
  'BRAND_CANNOT_SPEND' => .brandCannotSpend,
  'NO_BUDGET' => .noBudget,
  'BUDGET_ABOVE_MAX' => .budgetAboveMax,
  'BELOW_PACKAGE_MINIMUM' => .belowPackageMinimum,
  'YOUTH_MONEY_MISSION' => .youthMoneyMission,
  'EVENTS_ALREADY_RUN' => .eventsAlreadyRun,
  'NO_BILLING_MEMBER' => .noBillingMember,
  'FEE_NOT_COVERED' => .feeNotCovered,
  'QUIZ_NOT_REVIEWED' => .quizNotReviewed,
  'ALREADY_CLOSED' => .alreadyClosed,
  'EVENTS_STILL_RUNNING' => .eventsStillRunning,
  _ => .unknown,
};

/// The reason an upcoming event cannot join a campaign. Absent is null, which
/// means it can; a word this build predates is [SponsorEventBlockedReason.unknown]
/// so the row still refuses.
SponsorEventBlockedReason? blockedReasonFromName(String? source) =>
    switch (source) {
      null => null,
      'YOUTH_MONEY_MISSION' => .youthMoneyMission,
      'YOUTH_CATEGORY' => .youthCategory,
      'CAMPAIGN_CLOSED' => .campaignClosed,
      'EVENT_AFTER_TERM' => .eventAfterTerm,
      _ => .unknown,
    };

MissionTemplateKind missionTemplateFromModel(
  SponsorModelMissionTemplate source,
) => switch (source) {
  .FINISH_EVENT => .finishEvent,
  .PLAY_GAMES => .playGames,
  .SOLVE_PUZZLE => .solvePuzzle,
  .PUZZLE_STREAK => .puzzleStreak,
  .BRING_A_FRIEND => .bringAFriend,
  .WATCH_MINUTES => .watchMinutes,
  .BRAND_QUIZ => .brandQuiz,
  .NEWSLETTER_OPT_IN => .newsletterOptIn,
  .UNKNOWN => .unknown,
};

MissionRewardKind rewardKindFromModel(SponsorModelRewardType source) =>
    switch (source) {
      .CASH => .cash,
      .PROMO_CODE => .promoCode,
      .UNKNOWN => .unknown,
    };

MissionPushKind pushKindFromModel(SponsorModelMissionPushKind source) =>
    switch (source) {
      .PROGRESS => .progress,
      .CLAIMABLE => .claimable,
      .PAID => .paid,
      .FUND => .fund,
      .UNKNOWN => .unknown,
    };

SponsorQuizStatus quizStatusFromModel(SponsorModelQuizStatus source) =>
    switch (source) {
      .DRAFT => .draft,
      .PENDING_REVIEW => .pendingReview,
      .APPROVED => .approved,
      .REJECTED => .rejected,
      .UNKNOWN => .unknown,
    };

SponsorStatementKind statementKindFromModel(SponsorModelStatementKind source) =>
    switch (source) {
      .CAMPAIGN_RESERVED => .campaignReserved,
      .CAMPAIGN_RELEASED => .campaignReleased,
      .MISSION_PAID => .missionPaid,
      .FEE_CHARGED => .feeCharged,
      .BOOST_ESCROWED => .boostEscrowed,
      .BOOST_RELEASED => .boostReleased,
      .BOOST_PAID => .boostPaid,
      .UNKNOWN => .unknown,
    };

MissionStatus missionStatusFromModel(SponsorModelMissionStatus source) =>
    switch (source) {
      .DRAFT => .draft,
      .ACTIVE => .active,
      .EXHAUSTED => .exhausted,
      .ENDED => .ended,
      .REFUNDED => .refunded,
      .UNKNOWN => .unknown,
    };

MissionClaimState claimStateFromModel(SponsorModelClaimState source) =>
    switch (source) {
      .ACTIVE => .active,
      .CLAIMABLE => .claimable,
      .PAID => .paid,
      .EXPIRED => .expired,
      .UNKNOWN => .unknown,
    };

/// The name the server knows a template by.
///
/// [MissionTemplateKind.unknown] has no wire name — it exists so an old client
/// can render a template it predates, never so it can buy one.
String missionTemplateToWire(MissionTemplateKind template) =>
    switch (template) {
      .finishEvent => 'FINISH_EVENT',
      .playGames => 'PLAY_GAMES',
      .solvePuzzle => 'SOLVE_PUZZLE',
      .puzzleStreak => 'PUZZLE_STREAK',
      .bringAFriend => 'BRING_A_FRIEND',
      .watchMinutes => 'WATCH_MINUTES',
      .brandQuiz => 'BRAND_QUIZ',
      .newsletterOptIn => 'NEWSLETTER_OPT_IN',
      .unknown => throw ArgumentError(
        'A template this build does not know cannot be bought',
      ),
    };
