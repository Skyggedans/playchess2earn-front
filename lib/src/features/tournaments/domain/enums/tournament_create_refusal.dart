/// A reason the server refused to create a tournament.
///
/// These are the codes `ApiErrorCode` reserves for the create wizard. Their
/// HTTP statuses are shared with refusals that mean something else — a 400 is
/// also a schedule too close, a 403 also a suspended account — so the code in
/// the body is the only thing that tells them apart, and each one is a
/// different sentence to the organizer reading it.
enum TournamentCreateRefusal {
  /// No such brand, not a member, or a role that cannot spend — one code on
  /// purpose, so the answer never says which brands exist and in what state.
  sponsorNotAllowed('SPONSOR_NOT_ALLOWED'),

  /// The caller may spend for the brand, but nobody on it is set to be billed.
  sponsorNoBillingMember('SPONSOR_NO_BILLING_MEMBER'),

  /// The campaign named is not this brand's, or is not running.
  sponsorCampaignNotLive('SPONSOR_CAMPAIGN_NOT_LIVE'),

  /// The brand's contribution is under the campaign's per-event floor.
  sponsorBoostBelowMin('SPONSOR_BOOST_BELOW_MIN'),

  /// The brand's contribution is over the campaign's per-event cap.
  sponsorBoostAboveMax('SPONSOR_BOOST_ABOVE_MAX'),

  /// The campaign has less left to commit than the contribution asked for.
  sponsorCampaignBudgetExceeded('SPONSOR_CAMPAIGN_BUDGET_EXCEEDED'),

  /// The brand's billing member cannot cover the contribution — not the
  /// organizer's balance.
  sponsorInsufficientFunds('SPONSOR_INSUFFICIENT_FUNDS'),

  /// The organizer cannot cover the prize fund they are guaranteeing.
  insufficientFunds('TOURNAMENT_INSUFFICIENT_FUNDS'),

  /// The organizer has created as many tournaments today as anybody may.
  dailyQuota('TOURNAMENT_DAILY_QUOTA'),

  /// The campaign refused the event between the check and the write; nothing
  /// was created or held.
  campaignChanged('SPONSOR_CAMPAIGN_CHANGED'),

  /// A youth event, and the brand's category is not carried for all ages.
  youthCategory('SPONSOR_YOUTH_CATEGORY'),

  /// A youth event, and the campaign named already pays money missions.
  youthMoneyMission('SPONSOR_YOUTH_MONEY_MISSION'),

  /// The campaign is running, and this event starts after the term the brand
  /// bought ends. The remedy is the event's own date, not another campaign.
  sponsorEventAfterTerm('SPONSOR_EVENT_AFTER_TERM');

  const TournamentCreateRefusal(this.code);

  /// The exact string the server sends. Kept on the value rather than in a map,
  /// so adding a value without its wire code cannot compile.
  final String code;

  /// The refusal the server named, or null for anything else.
  static TournamentCreateRefusal? fromCode(String? code) {
    if (code == null) return null;

    return values.where((value) => value.code == code).firstOrNull;
  }
}
