/// What a pawn can be promoted to, plus the small [gift] picked up on the way
/// (EG-815). [king] is the top tier — the "King promotion".
enum PrizeTier {
  gift,
  knight,
  bishop,
  rook,
  queen,
  king,

  /// A tier this build cannot read; drawn as a plain prize.
  unknown;

  bool get isPiece => this != gift && this != unknown;

  /// The five pieces a pawn can become, in the order the draw walks them.
  static const pieces = [knight, bishop, rook, queen, king];

  /// Every tier a prize table can list, gift first.
  static const listed = [gift, knight, bishop, rook, queen, king];
}

/// What a prize is worth.
enum PrizeKind {
  /// Money, paid as a bonus on the bonus balance.
  cash,

  /// Nothing that moves money: the win is recorded and shown.
  trophy,

  /// AI analysis credits — only ever the fallback of a spent cash tier.
  aiCredits,

  unknown,
}

/// Why a cash prize was paid as credits or a trophy instead.
enum PrizeFallbackReason {
  /// The tier's issue cap for the campaign was already reached.
  tierCap,

  /// Paying it would have taken the campaign past its budget.
  budgetExhausted,

  unknown,
}

/// Where a campaign is in its life.
enum PromotionCampaignStatus { draft, active, closed, unknown }

/// The draw a campaign runs. One value today.
enum PromotionMechanic { pawnPromotion, unknown }

enum PromotionAttemptStatus {
  inProgress,

  /// Taken on the way: the attempt ended with whatever gifts it picked up.
  captured,

  /// Reached the eighth rank and was promoted.
  promoted,

  unknown;

  bool get isFinished => this != inProgress;
}

/// What one step did to the pawn.
enum PromotionStepOutcome {
  advance,

  /// Advanced and picked up a gift.
  gift,

  captured,

  unknown,
}

/// Which finished rounds a campaign counts.
enum PromotionGameKind {
  /// Every finished round, casual included.
  any,

  /// Staked rounds and tournament games.
  rated,

  /// Staked rounds only.
  staked,
}

/// Why a finished round did not count toward a campaign.
enum PromotionExclusionReason {
  annulled,
  serviceOpponent,
  linkedOpponent,
  notRated,
  notStaked,
  tooShort,
  unknown,
}
