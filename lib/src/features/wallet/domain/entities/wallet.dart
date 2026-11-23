import 'package:freezed_annotation/freezed_annotation.dart';

part 'wallet.freezed.dart';

/// A blockchain network we accept. An address belongs to a network, not a token.
enum WalletNetwork { eth, trx }

/// A stablecoin we accept, both USD-pegged 1:1.
enum WalletToken { usdt, usdc }

/// The kind of a ledger movement, for grouping in the Wallet tab's ledger.
enum WalletTxType {
  cryptoDeposit,
  cryptoWithdrawal,
  fiatDeposit,
  fiatWithdrawal,
  gameReserve,
  gameReserveRelease,
  gameWin,
  gameLoss,
  commission,
  referralBonus,
  adjustment,

  /// The cancel penalty: an abort, or a round voided against its no-show.
  cancelPenalty,

  /// What a fair-play verdict took, given back when an appeal overturned it.
  fairPlayClawbackReturn,

  /// A Tribunal reviewer's share of a confirmed case's fine — pay for the
  /// review, which is why it is not filed with the game movements.
  moderatorFee,

  /// A pack of AI game analysis credits, bought from the balance (EG-807).
  aiAnalysisPurchase,

  /// A movement type this client build does not know about yet.
  unknown,
}

/// Lifecycle of an inbound deposit.
enum WalletDepositStatus {
  detected,
  confirmed,
  credited,
  sweeping,
  swept,
  failed,
}

/// What a deposit request looks like to the person who made it.
///
/// Derived on the server from the transfers matched to the request and the
/// clock, never stored. Money outranks the clock: [expired] means the window
/// closed with nothing on the address, never that a payment was refused —
/// anything that arrives is credited whatever this says.
enum WalletDepositIntentState {
  /// Nothing has arrived and the window is still open.
  awaiting,

  /// Something arrived and is gathering confirmations.
  detected,

  /// Less than was promised has been credited.
  partial,

  /// What was promised, give or take a cent.
  matched,

  /// More than was promised. Credited in full.
  overpaid,

  /// The window closed with nothing on the address.
  expired,

  /// The user started over.
  cancelled,

  /// A newer request replaced this one.
  superseded,

  /// Every transfer against this request failed.
  rejected,

  /// A state this client build does not know about yet.
  unknown,
}

/// Which side of the amount a withdrawal's fee was taken from.
///
/// [added] is historical — the fee sat on top and the chain carried the amount
/// in full. [deducted] is current. A row keeps the mode it was written under, so
/// history is never re-read under rules that did not exist at the time.
enum WalletWithdrawalFeeMode { added, deducted }

/// Lifecycle of an outbound withdrawal.
enum WalletWithdrawalStatus {
  requested,
  approved,
  processing,
  completed,
  rejected,
  failed,

  /// The owner called it back before anyone approved it; the money is back.
  cancelled,

  /// Filed past the no-verification allowance; reserved, goes out by itself
  /// once the identity check passes.
  awaitingKyc,

  /// A status this client build does not know yet.
  unknown,
}

/// The user's off-chain USD balance, in the buckets the wallet talks about.
///
/// [availableUsd] is spendable. [pendingUsd] is held, and held money is two
/// different things: [escrowUsd] is staked in games that have not finished and
/// [pendingWithdrawalUsd] is already on its way out. The two add up to
/// [pendingUsd] — the server derives one from the other so they cannot drift.
///
/// The counts say how many stakes and how many requests that money is spread
/// across, so the popover can say "staked in 2 games" without a second call.
@Freezed(fromJson: false, toJson: false)
abstract class WalletBalance with _$WalletBalance {
  const factory WalletBalance({
    required double availableUsd,
    required double pendingUsd,
    required String currency,
    @Default(0) double escrowUsd,
    @Default(0) int escrowStakeCount,
    @Default(0) double pendingWithdrawalUsd,
    @Default(0) int pendingWithdrawalCount,
  }) = _WalletBalance;
}

/// One movement of the balance ledger. [amount] is signed; [balanceAfter] is the
/// available balance once applied.
@Freezed(fromJson: false, toJson: false)
abstract class WalletTransaction with _$WalletTransaction {
  const factory WalletTransaction({
    required WalletTxType type,
    required double amount,
    required double balanceAfter,
    String? referenceType,
    String? referenceId,
    DateTime? createdAt,
  }) = _WalletTransaction;
}

/// A network this deployment currently accepts. Chains are enabled per
/// environment, so the UI offers what the backend advertises instead of the full
/// [WalletNetwork] enum — asking for a disabled chain is a rejected request.
///
/// Carries the facts that do not depend on who is asking, so a form can draw the
/// fee and the floor without a per-user call. [minWithdrawalUsd] arrives already
/// raised above the fee, so it can be compared against directly.
@Freezed(fromJson: false, toJson: false)
abstract class WalletNetworkInfo with _$WalletNetworkInfo {
  const factory WalletNetworkInfo({
    required WalletNetwork network,
    required List<WalletToken> supportedTokens,
    required int confirmationsRequired,
    required double withdrawalFeeUsd,
    required double minWithdrawalUsd,
    required double dailyWithdrawalLimitUsd,

    /// Transaction-link template with `{tx}` where the hash goes. Empty when
    /// this deployment has no explorer for the chain.
    required String explorerTxUrl,

    /// Minutes the chain takes once a payout is sent. 0 means unknown, and the
    /// UI hides it rather than inventing a figure.
    @Default(0) int withdrawalEtaMinutes,
  }) = _WalletNetworkInfo;
}

/// A deposit address plus the tokens it accepts and how many confirmations a
/// deposit waits for.
@Freezed(fromJson: false, toJson: false)
abstract class WalletDepositAddress with _$WalletDepositAddress {
  const factory WalletDepositAddress({
    required WalletNetwork network,
    required String address,
    required List<WalletToken> supportedTokens,
    required int confirmationsRequired,

    /// The floor a deposit request may promise — never a floor on what the
    /// chain may deliver. Anything that arrives is credited in full.
    required double minDepositUsd,

    /// The caller's own deposit cap, null when they have set none.
    WalletDepositLimit? responsible,
  }) = _WalletDepositAddress;
}

/// The deposit cap that binds right now, and what is left of it.
///
/// One period, not three: the form draws exactly one usage bar, so the server
/// picks the cap with the least room rather than making the client work out
/// which of daily, weekly and monthly it is up against.
@Freezed(fromJson: false, toJson: false)
abstract class WalletDepositLimit with _$WalletDepositLimit {
  const factory WalletDepositLimit({
    /// `DAY`, `WEEK` or `MONTH`.
    required String period,
    required double capUsd,
    required double usedUsd,
    required double remainingUsd,
    required DateTime resetsAt,
    DateTime? setAt,
  }) = _WalletDepositLimit;

  const WalletDepositLimit._();

  bool get isReached => remainingUsd <= 0;

  /// How full the window is, 0..1.
  double get usage => capUsd <= 0 ? 0 : (usedUsd / capUsd).clamp(0.0, 1.0);

  bool get isNearlyUsedUp => usage >= 0.85;
}

/// One inbound deposit for the Wallet tab's history.
@Freezed(fromJson: false, toJson: false)
abstract class WalletDeposit with _$WalletDeposit {
  const factory WalletDeposit({
    required WalletNetwork network,
    required WalletToken token,
    required double amount,
    required double amountUsd,
    required WalletDepositStatus status,
    required String txHash,
    required int confirmations,
    DateTime? createdAt,
  }) = _WalletDeposit;
}

/// A deposit the user said they were about to make, and how far along it is.
///
/// It promises nothing about the chain: a transfer is credited in full whether
/// it matches this, arrives in the wrong token, or lands after [expiresAt].
/// [unmatchedDeposits] carries exactly those strays, so the screen can name them
/// rather than appearing to have missed the money.
@Freezed(fromJson: false, toJson: false)
abstract class WalletDepositIntent with _$WalletDepositIntent {
  const factory WalletDepositIntent({
    required int id,
    required WalletNetwork network,
    required WalletToken token,
    required String address,
    required double expectedAmountUsd,
    required double receivedAmountUsd,
    required WalletDepositIntentState state,

    /// At least one transfer failed. A badge alongside [state], not a state —
    /// a reorg must not hide a payment that survived.
    required bool isRejected,

    /// The slowest transfer still waiting; equal to [confirmationsRequired]
    /// when nothing is pending.
    required int confirmations,
    required int confirmationsRequired,
    required double minDepositUsd,

    /// Transaction-link template with `{tx}` where the hash goes.
    required String explorerTxUrl,
    required DateTime expiresAt,
    required List<WalletDeposit> deposits,
    required List<WalletDeposit> unmatchedDeposits,

    /// The balance as it stands, so the credited screen can show the new total.
    required double balanceUsd,
    DateTime? createdAt,
  }) = _WalletDepositIntent;
}

/// Where the account stands in identity verification.
enum WalletVerificationStatus {
  notStarted,
  draft,
  inReview,
  approved,
  rejected,
}

/// What a withdrawal would cost, before one is filed.
///
/// An amount that cannot go through comes back as [isValid] false with a
/// [rejectionReason] rather than an error, so a form does not flash an error
/// while the amount is still being typed. [availableUsd] and [maxAmountUsd] are
/// advisory — funds are checked by the server at submission.
@Freezed(fromJson: false, toJson: false)
abstract class WalletWithdrawalQuote with _$WalletWithdrawalQuote {
  const factory WalletWithdrawalQuote({
    required WalletNetwork network,
    required bool areWithdrawalsEnabled,
    required double feeUsd,
    required double minAmountUsd,
    required double dailyLimitUsd,
    required double dailyRemainingUsd,
    required double availableUsd,

    /// What a "max" control fills in: the lower of the balance and the limit.
    required double maxAmountUsd,
    required bool isValid,
    double? amountUsd,
    double? netAmountUsd,
    String? rejectionReason,

    /// The machine-readable refusal. Branch on this, never on
    /// [rejectionReason] — the sentence is copy and is free to be reworded.
    String? rejectionCode,
    @Default(false) bool isVerified,
    @Default(WalletVerificationStatus.notStarted)
    WalletVerificationStatus verificationStatus,

    /// True only when THIS amount is refused for want of a verified identity,
    /// so the form cannot send somebody off to fix the wrong thing.
    @Default(false) bool isVerificationRequired,

    /// Null while the allowance is not enforced — the absence is the signal.
    double? unverifiedAllowanceUsd,
    double? unverifiedUsedUsd,
    double? unverifiedRemainingUsd,

    /// When today's daily limit window resets (the next UTC midnight).
    DateTime? dailyResetsAt,
  }) = _WalletWithdrawalQuote;
}

/// One withdrawal request and its progress.
///
/// [isUnderReview] and [heldUntil] are the two ways a request can be waiting on
/// something other than the chain: a person, or a clock. Why a person is
/// looking is deliberately not part of this — a hold can be a fair-play review,
/// and that is never public.
@Freezed(fromJson: false, toJson: false)
abstract class WalletWithdrawal with _$WalletWithdrawal {
  const factory WalletWithdrawal({
    required int id,
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    required double feeUsd,
    required double totalChargeUsd,

    /// What the chain actually carries.
    required double netAmount,
    required WalletWithdrawalFeeMode feeMode,
    required WalletWithdrawalStatus status,
    String? txHash,

    /// Why a person refused the request.
    String? rejectionReason,

    /// Why the chain refused it — a revert, a stuck nonce. Never set alongside
    /// [rejectionReason]: one is a decision, the other an outcome.
    String? failureReason,
    DateTime? createdAt,

    /// When the transaction was broadcast.
    DateTime? submittedAt,
    @Default(false) bool isUnderReview,

    /// When a timed hold stops applying.
    DateTime? heldUntil,

    /// When it became approved — the time of the Processing step.
    DateTime? approvedAt,

    /// When it was credited — the time of the Credited step.
    DateTime? completedAt,

    /// When the owner cancelled it.
    DateTime? cancelledAt,

    /// When the current manual hold began — the time of the manual-check step.
    DateTime? reviewStartedAt,

    /// When a verification released a request that was waiting for one.
    DateTime? kycReleasedAt,

    /// 1-based place among the requests waiting to be sent, null otherwise.
    int? queuePosition,

    /// How long a manual review usually takes.
    @Default(2) int reviewEtaHours,

    /// The server's verdict: the owner may cancel it now. Never worked out here
    /// from the status — an automatic payout is not cancellable at all.
    @Default(false) bool isCancellable,
  }) = _WalletWithdrawal;

  const WalletWithdrawal._();

  /// How long it took from the request to the credit, null until both are known.
  Duration? get totalTime {
    final start = createdAt;
    final end = completedAt;

    if (start == null || end == null) return null;

    return end.difference(start);
  }

  /// Whether anything further will happen on its own. A settled request is not
  /// worth polling and its timeline never moves again.
  bool get isSettled => switch (status) {
    .requested || .approved || .processing || .awaitingKyc => false,
    .completed || .rejected || .failed || .cancelled || .unknown => true,
  };
}

/// A destination this user has already been paid out to — the only kind
/// auto-withdrawal is allowed to target.
@Freezed(fromJson: false, toJson: false)
abstract class WalletPayoutAddress with _$WalletPayoutAddress {
  const factory WalletPayoutAddress({
    required WalletNetwork network,
    required WalletToken token,
    required String address,
  }) = _WalletPayoutAddress;
}

/// The standing instruction, plus what the form needs to draw itself:
/// [minThresholdUsd] is the floor the server enforces and
/// [availableAddresses] is the only set of destinations it will accept.
@Freezed(fromJson: false, toJson: false)
abstract class WalletAutoWithdrawal with _$WalletAutoWithdrawal {
  const factory WalletAutoWithdrawal({
    required bool isEnabled,
    required double minThresholdUsd,
    required List<WalletPayoutAddress> availableAddresses,
    double? thresholdUsd,
    WalletNetwork? network,
    WalletToken? token,
    String? toAddress,
  }) = _WalletAutoWithdrawal;
}

/// What `POST /wallet/withdrawal-code` answers: a code is on its way.
@Freezed(fromJson: false, toJson: false)
abstract class WalletWithdrawalCode with _$WalletWithdrawalCode {
  const factory WalletWithdrawalCode({
    /// The masked address of record — enough to recognise, never enough to read
    /// over somebody's shoulder.
    required String sentTo,
    required DateTime expiresAt,
    required DateTime resendAvailableAt,
    required int codeLength,
    required int attemptsAllowed,
  }) = _WalletWithdrawalCode;
}
