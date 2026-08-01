import 'package:freezed_annotation/freezed_annotation.dart';

part 'wallet.freezed.dart';

/// A blockchain network we accept. An address belongs to a network, not a token.
enum WalletNetwork { eth, trx }

/// A stablecoin we accept, both USD-pegged 1:1.
enum WalletToken { usdt, usdc }

/// The kind of a ledger movement, for grouping in the Balance tab.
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

/// Lifecycle of an outbound withdrawal.
enum WalletWithdrawalStatus {
  requested,
  approved,
  processing,
  completed,
  rejected,
  failed,
}

/// The user's off-chain USD balance. [availableUsd] is spendable; [pendingUsd] is
/// held (an open bet stake or an in-flight withdrawal).
@Freezed(fromJson: false, toJson: false)
abstract class WalletBalance with _$WalletBalance {
  const factory WalletBalance({
    required double availableUsd,
    required double pendingUsd,
    required String currency,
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
@Freezed(fromJson: false, toJson: false)
abstract class WalletNetworkInfo with _$WalletNetworkInfo {
  const factory WalletNetworkInfo({
    required WalletNetwork network,
    required List<WalletToken> supportedTokens,
    required int confirmationsRequired,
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
  }) = _WalletDepositAddress;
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

/// One withdrawal request and its progress.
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
    required WalletWithdrawalStatus status,
    String? txHash,
    String? rejectionReason,
    DateTime? createdAt,
  }) = _WalletWithdrawal;
}
