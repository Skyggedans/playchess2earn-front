/// The six limits a player can set for themselves.
enum ResponsibleLimitField {
  depositDaily,
  depositWeekly,
  depositMonthly,
  stakePerGame,
  lossDaily,
  lossWeekly,

  /// A field this build does not know. The server grew a limit; render nothing
  /// rather than crash the whole screen over it.
  unknown;

  /// Whether this limit counts money coming in.
  bool get isDeposit =>
      this == .depositDaily ||
      this == .depositWeekly ||
      this == .depositMonthly;

  /// Whether this limit counts net losses.
  bool get isLoss => this == .lossDaily || this == .lossWeekly;
}

/// The two shapes a self-imposed pause takes.
enum ResponsibleBreakKind {
  /// A fixed pause. Ends on its own, and cannot be cut short.
  timeout,

  /// The strongest step. Never ends on its own — coming back has to be asked for.
  selfExclusion,

  unknown,
}

/// What became of the balance a self-exclusion tried to return.
enum ResponsibleBreakPayoutState {
  /// The exclusion has just started; the answer has not come back yet.
  pending,

  /// A withdrawal was filed. It settles on the chain's own schedule.
  filed,

  /// No address the player has ever been paid out to, so nothing was sent.
  noDestination,

  /// The balance is under the payout minimum, so it stays on the account.
  belowMinimum,

  /// Nothing available to return.
  nothingToPay,

  unknown,
}
