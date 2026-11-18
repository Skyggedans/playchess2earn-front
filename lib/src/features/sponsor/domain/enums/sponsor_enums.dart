/// Whether a brand's line of business needs a human before we carry it.
///
/// This is the one compliance gate the platform actually runs, and the client
/// says so rather than implying the other four from the design exist. It knows
/// nothing about the viewer's jurisdiction and nothing about their age.
enum SponsorCategoryPolicy {
  allowed,
  restricted,
  blocked,

  /// A policy this build predates. Treated as [restricted] — the cautious read.
  unknown;

  bool get needsReview => this != allowed;
}

/// Where a brand is in its life on the platform.
enum SponsorStatus {
  draft,
  pendingReview,
  verified,
  restricted,
  rejected,
  closed,

  /// A state this build predates. Rendered neutrally rather than crashing.
  unknown;

  /// Whether the brand may fund anything right now.
  bool get canSpend => this == verified;

  /// Whether `/sponsor/{slug}` renders it to the world.
  ///
  /// A suspended brand keeps its page: the events it already funded are real
  /// and it is named on them, so taking the page down would orphan every link
  /// on those tournaments.
  bool get isPublicFacing => this == verified || this == restricted;
}

/// What a person may do on behalf of a brand.
enum SponsorRole {
  owner,
  manager,
  finance,
  analyst,
  unknown;

  bool get canEditBrand => this == owner || this == manager;

  bool get canSpend => this == owner || this == finance;

  bool get canManageMembers => this == owner;
}

/// A campaign's life.
///
/// Only [live] is funded, and that is the whole point of the state: escrow has
/// to cover what a campaign promises before any of it is advertised to a
/// player.
enum SponsorCampaignStatus {
  /// Being composed. Nothing is held; the name and the budget are editable.
  draft,

  /// Funded and running. Events attach while budget remains.
  live,

  /// Every attached event has settled.
  completed,

  /// Withdrawn. Whatever was held has been released.
  cancelled,

  /// A state this build predates. Rendered neutrally rather than crashing.
  unknown;

  bool get isEditable => this == draft;

  bool get isTerminal => this == completed || this == cancelled;
}

/// Where one of the brand's events is in its life.
///
/// Mirrored here rather than imported from the tournaments feature: `sponsor`
/// already keeps its own copy of every backend enum it needs, and one status
/// is not worth a dependency on another feature's domain.
enum SponsorEventStatus {
  scheduled,
  running,
  finishing,
  completed,
  canceled,

  /// A state this build predates. Rendered neutrally rather than crashing.
  unknown;

  bool get isLive => this == running || this == finishing;

  bool get isTerminal => this == completed || this == canceled;
}

/// Why a campaign cannot be launched or closed right now.
///
/// The server sends the reason, the client owns the sentence — so wording and
/// server rules cannot drift apart across a release.
enum CampaignBlocker {
  notDraft,
  brandCannotSpend,
  noBudget,
  budgetAboveMax,
  belowPackageMinimum,
  youthMoneyMission,
  eventsAlreadyRun,
  noBillingMember,
  feeNotCovered,
  quizNotReviewed,
  alreadyClosed,
  eventsStillRunning,

  /// A refusal this build predates. Says "not right now" and no more.
  unknown,
}

/// Why one of the brand's upcoming events cannot go into a campaign.
///
/// The server decides; an absent reason means the event can be added. The
/// client owns the sentence.
enum SponsorEventBlockedReason {
  youthMoneyMission,
  youthCategory,
  campaignClosed,

  /// The event starts after the campaign's term ends, so the campaign cannot
  /// hold it: it waits for every event it has before it closes.
  eventAfterTerm,

  /// A reason this build predates. The row stays unselectable, because the
  /// server said no.
  unknown,
}

/// What a sponsor can actually buy.
///
/// A closed set on the server too — the catalog is a Kotlin enum, not a table a
/// brand writes — so an [unknown] here means this build predates a template,
/// never that somebody invented one.
enum MissionTemplateKind {
  finishEvent,
  playGames,
  solvePuzzle,
  puzzleStreak,
  bringAFriend,
  watchMinutes,
  brandQuiz,
  newsletterOptIn,
  unknown,
}

/// Where a brand's quiz is between being written and being playable.
///
/// A quiz is the one place on the platform where a sponsor's own words reach a
/// player attached to money, so it does not go live because the brand pressed
/// save — [approved] is a person's decision, and every edit drops it back to
/// [draft].
enum SponsorQuizStatus {
  draft,
  pendingReview,
  approved,
  rejected,

  /// A state this build predates. Rendered neutrally rather than crashing.
  unknown;

  /// Whether players can be served it right now.
  bool get isLive => this == approved;

  /// Whether it is sitting in somebody's queue.
  bool get isWaiting => this == pendingReview;
}

/// What a mission hands over when it pays.
///
/// A code mission has no money budget at all — its ceiling is the size of the
/// pool the brand pasted in — so the two are not two settings of one thing, and
/// a card that showed a code mission's reward as an amount would show zero.
enum MissionRewardKind {
  cash,
  promoCode,

  /// A kind this build predates. Rendered as neither rather than as cash.
  unknown;

  bool get isCode => this == promoCode;
}

/// A mission's life inside its campaign.
enum MissionStatus {
  draft,
  active,
  exhausted,
  ended,
  refunded,
  unknown;

  bool get isOpen => this == active;

  bool get isTerminal => this == ended || this == refunded;
}

/// What a frame on the player's own missions topic says happened.
enum MissionPushKind {
  progress,
  claimable,
  paid,
  fund,

  /// A kind this build predates. The frame is ignored, never guessed at.
  unknown,
}

/// Where one player stands on one mission.
enum MissionClaimState {
  active,
  claimable,
  paid,
  expired,
  unknown;

  bool get isTerminal => this == paid || this == expired;
}

/// What a line of a brand's money statement says happened.
enum SponsorStatementKind {
  /// Launch held the platform fee and the mission budget in one row.
  campaignReserved,

  /// Came back from the campaign hold: before each mission payout, and the rest
  /// at close.
  campaignReleased,
  missionPaid,
  feeCharged,
  boostEscrowed,
  boostReleased,
  boostPaid,

  /// A kind this build predates. Printed as "Other", never guessed at.
  unknown,
}

/// What a person agreed to let a brand do with their details.
enum SponsorConsentPurpose {
  /// Mail from the brand, earned through a mission.
  newsletter,

  /// The brand shows the winner's nickname, avatar and placing on a badge.
  winnerBadge,

  /// The brand names the winner in its own posts and press.
  nameInMedia,

  /// A purpose this build predates. Listed under no heading it knows.
  unknown;

  /// The word the server's `SponsorConsentPurpose` goes by.
  String get wireName => switch (this) {
    newsletter => 'NEWSLETTER',
    winnerBadge => 'WINNER_BADGE',
    nameInMedia => 'NAME_IN_MEDIA',
    unknown => 'UNKNOWN',
  };

  /// Anything this build does not know becomes [unknown], so a purpose the
  /// server adds later cannot blank a list.
  static SponsorConsentPurpose fromWire(String? source) => switch (source) {
    'NEWSLETTER' => newsletter,
    'WINNER_BADGE' => winnerBadge,
    'NAME_IN_MEDIA' => nameInMedia,
    _ => unknown,
  };
}

/// How one of a campaign's five gates came out.
enum CampaignCheckStatus {
  pass,
  warn,
  block,

  /// A verdict this build predates. Drawn neutrally.
  unknown;

  static CampaignCheckStatus fromWire(String? source) => switch (source) {
    'PASS' => pass,
    'WARN' => warn,
    'BLOCK' => block,
    _ => unknown,
  };
}

/// Why a gate came out the way it did. The client owns the sentence for each;
/// the server owns the rule.
enum CampaignCheckCode {
  categoryAllowed,
  categoryRestricted,
  categoryBlocked,
  eventClassOk,
  youthMoneyMission,
  youthCategory,
  integrityOk,
  winnersOptIn,
  escrowCovered,
  escrowHeld,
  boostsNotCovered,
  moneyOff,
  feeNotCovered,
  noBillingMember,

  /// A reason this build predates. Its row is left out rather than guessed at.
  unknown;

  static CampaignCheckCode fromWire(String? source) => switch (source) {
    'CATEGORY_ALLOWED' => categoryAllowed,
    'CATEGORY_RESTRICTED' => categoryRestricted,
    'CATEGORY_BLOCKED' => categoryBlocked,
    'EVENT_CLASS_OK' => eventClassOk,
    'YOUTH_MONEY_MISSION' => youthMoneyMission,
    'YOUTH_CATEGORY' => youthCategory,
    'INTEGRITY_OK' => integrityOk,
    'WINNERS_OPT_IN' => winnersOptIn,
    'ESCROW_COVERED' => escrowCovered,
    'ESCROW_HELD' => escrowHeld,
    'BOOSTS_NOT_COVERED' => boostsNotCovered,
    'MONEY_OFF' => moneyOff,
    'FEE_NOT_COVERED' => feeNotCovered,
    'NO_BILLING_MEMBER' => noBillingMember,
    _ => unknown,
  };
}

/// Where on the platform a brand was shown, as the sponsor beacon names it
/// (EG-785). The wire word is the value's own name; the server keeps the same
/// closed set and drops a placement it does not know.
enum SponsorBeaconPlacement {
  /// The brand band that opens a sponsored event's header.
  tournamentHero,

  /// The brand's own card in the tournament rail, beside the boards.
  tournamentCard,

  /// The brand's band over its sponsored rows in the lobby.
  lobbyRow,

  /// A sponsor's winner badge on a champion's profile.
  winnerBadge,

  /// The brand's public page.
  sponsorPage,
}

/// What happened to a placement: it was drawn, or the viewer followed it.
enum SponsorBeaconKind { impression, click }
