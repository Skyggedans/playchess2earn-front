// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'wallet.freezed.dart';
part 'wallet.g.dart';

/// Mirrors the backend `CryptoNetwork`.
enum WalletModelNetwork { ETH, TRX }

/// Mirrors the backend `CryptoToken`.
enum WalletModelToken { USDT, USDC }

/// Mirrors the backend `BalanceTxType`.
///
/// [UNKNOWN] is client-only: the backend enum grows independently of app
/// releases, so an unrecognised wire value decodes here instead of throwing and
/// taking the whole transactions list down on an already-shipped client.
enum WalletTransactionModelType {
  CRYPTO_DEPOSIT,
  CRYPTO_WITHDRAWAL,
  FIAT_DEPOSIT,
  FIAT_WITHDRAWAL,
  GAME_RESERVE,
  GAME_RESERVE_RELEASE,
  GAME_WIN,
  GAME_LOSS,
  COMMISSION,
  REFERRAL_BONUS,
  ADJUSTMENT,
  CANCEL_PENALTY,
  FAIRPLAY_CLAWBACK_RETURN,
  MODERATOR_FEE,
  AI_ANALYSIS_PURCHASE,
  UNKNOWN,
}

/// Mirrors the backend `CryptoDepositStatus`.
enum WalletDepositModelStatus {
  DETECTED,
  CONFIRMED,
  CREDITED,
  SWEEPING,
  SWEPT,
  FAILED,
}

/// Mirrors the backend `CryptoDepositIntentState`.
///
/// [UNKNOWN] is client-only, for the same reason as
/// [WalletTransactionModelType.UNKNOWN]: the backend may learn a new state
/// before this build is replaced, and a deposit screen must not throw over one.
enum WalletDepositIntentModelState {
  AWAITING,
  DETECTED,
  PARTIAL,
  MATCHED,
  OVERPAID,
  EXPIRED,
  CANCELLED,
  SUPERSEDED,
  REJECTED,
  UNKNOWN,
}

/// Mirrors the backend `CryptoWithdrawalFeeMode`.
enum WalletWithdrawalModelFeeMode { ADDED, DEDUCTED }

/// Mirrors the backend `CryptoWithdrawalStatus`.
///
/// [UNKNOWN] is client-only: the backend enum grows independently of app
/// releases, so an unrecognised wire value decodes here instead of throwing and
/// taking the whole withdrawals list down on an already-shipped client.
enum WalletWithdrawalModelStatus {
  REQUESTED,
  APPROVED,
  PROCESSING,
  COMPLETED,
  REJECTED,
  FAILED,
  CANCELLED,
  AWAITING_KYC,
  UNKNOWN,
}

/// Wire model for `GET /wallet/balance`.
///
/// The bucket fields default rather than being required: a deployment running a
/// backend from before they existed simply omits them, and a balance that
/// throws is worse than one that reads as "nothing held".
@Freezed(copyWith: false, equal: false)
abstract class WalletBalanceModel with _$WalletBalanceModel {
  const factory WalletBalanceModel({
    required double availableUsd,
    required double pendingUsd,
    required String currency,
    @Default(0) double escrowUsd,
    @Default(0) int escrowStakeCount,
    @Default(0) double pendingWithdrawalUsd,
    @Default(0) int pendingWithdrawalCount,
  }) = _WalletBalanceModel;

  factory WalletBalanceModel.fromJson(Map<String, dynamic> json) =>
      _$WalletBalanceModelFromJson(json);
}

/// One ledger movement — `GET /wallet/transactions`. `createdAt` is epoch millis.
@Freezed(copyWith: false, equal: false)
abstract class WalletTransactionModel with _$WalletTransactionModel {
  const factory WalletTransactionModel({
    @JsonKey(unknownEnumValue: WalletTransactionModelType.UNKNOWN)
    required WalletTransactionModelType type,
    required double amount,
    required double balanceAfter,
    String? referenceType,
    String? referenceId,
    int? createdAt,
  }) = _WalletTransactionModel;

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) =>
      _$WalletTransactionModelFromJson(json);
}

/// Wire model for `GET /wallet/networks` — one enabled chain.
@Freezed(copyWith: false, equal: false)
abstract class WalletNetworkInfoModel with _$WalletNetworkInfoModel {
  const factory WalletNetworkInfoModel({
    required WalletModelNetwork network,
    required List<WalletModelToken> supportedTokens,
    required int confirmationsRequired,
    required double withdrawalFeeUsd,
    required double minWithdrawalUsd,
    required double dailyWithdrawalLimitUsd,
    required String explorerTxUrl,

    /// Minutes the chain takes once a payout is sent; 0 when the server does
    /// not say, and the UI then shows nothing.
    @Default(0) int withdrawalEtaMinutes,
  }) = _WalletNetworkInfoModel;

  factory WalletNetworkInfoModel.fromJson(Map<String, dynamic> json) =>
      _$WalletNetworkInfoModelFromJson(json);
}

/// The caller's own deposit cap, carried on the address the form already
/// loads. `resetsAt` and `setAt` are epoch millis.
@Freezed(copyWith: false, equal: false)
abstract class WalletDepositLimitModel with _$WalletDepositLimitModel {
  const factory WalletDepositLimitModel({
    required String period,
    required double capUsd,
    required double usedUsd,
    required double remainingUsd,
    required int resetsAt,
    int? setAt,
  }) = _WalletDepositLimitModel;

  factory WalletDepositLimitModel.fromJson(Map<String, dynamic> json) =>
      _$WalletDepositLimitModelFromJson(json);
}

/// Wire model for `GET /wallet/deposit-address`.
@Freezed(copyWith: false, equal: false)
abstract class WalletDepositAddressModel with _$WalletDepositAddressModel {
  const factory WalletDepositAddressModel({
    required WalletModelNetwork network,
    required String address,
    required List<WalletModelToken> supportedTokens,
    required int confirmationsRequired,
    required double minDepositUsd,

    /// Absent when the caller has set no deposit cap.
    WalletDepositLimitModel? responsible,
  }) = _WalletDepositAddressModel;

  factory WalletDepositAddressModel.fromJson(Map<String, dynamic> json) =>
      _$WalletDepositAddressModelFromJson(json);
}

/// One inbound deposit — `GET /wallet/deposits`. `createdAt` is epoch millis.
@Freezed(copyWith: false, equal: false)
abstract class WalletDepositModel with _$WalletDepositModel {
  const factory WalletDepositModel({
    required WalletModelNetwork network,
    required WalletModelToken token,
    required double amount,
    required double amountUsd,
    required WalletDepositModelStatus status,
    required String txHash,
    required int confirmations,
    int? createdAt,
  }) = _WalletDepositModel;

  factory WalletDepositModel.fromJson(Map<String, dynamic> json) =>
      _$WalletDepositModelFromJson(json);
}

/// One withdrawal — `GET /wallet/withdrawals` / `POST /wallet/withdraw` response.
@Freezed(copyWith: false, equal: false)
abstract class WalletWithdrawalModel with _$WalletWithdrawalModel {
  const factory WalletWithdrawalModel({
    required int id,
    required WalletModelNetwork network,
    required WalletModelToken token,
    required String toAddress,
    required double amount,
    required double feeUsd,
    required double totalChargeUsd,
    required double netAmount,
    required WalletWithdrawalModelFeeMode feeMode,
    @JsonKey(unknownEnumValue: WalletWithdrawalModelStatus.UNKNOWN)
    required WalletWithdrawalModelStatus status,
    String? txHash,
    String? rejectionReason,
    String? failureReason,
    int? createdAt,
    int? submittedAt,
    @Default(false) bool underReview,
    int? heldUntil,

    /// Epoch millis of each step the request has reached.
    int? approvedAt,
    int? completedAt,
    int? cancelledAt,
    int? reviewStartedAt,
    int? kycReleasedAt,

    /// 1-based place in the queue, null once it is not waiting in it.
    int? queuePosition,

    /// How long a manual review usually takes.
    @Default(2) int reviewEtaHours,

    /// The server's verdict on whether the owner may cancel it now.
    @Default(false) bool cancellable,
  }) = _WalletWithdrawalModel;

  factory WalletWithdrawalModel.fromJson(Map<String, dynamic> json) =>
      _$WalletWithdrawalModelFromJson(json);
}

/// Request body for `POST /wallet/deposit-intents`.
@Freezed(copyWith: false, equal: false)
abstract class WalletDepositIntentRequestModel
    with _$WalletDepositIntentRequestModel {
  const factory WalletDepositIntentRequestModel({
    required WalletModelNetwork network,
    required WalletModelToken token,
    required double expectedAmountUsd,
  }) = _WalletDepositIntentRequestModel;

  factory WalletDepositIntentRequestModel.fromJson(Map<String, dynamic> json) =>
      _$WalletDepositIntentRequestModelFromJson(json);
}

/// One deposit request — `/wallet/deposit-intents`. Timestamps are epoch millis.
@Freezed(copyWith: false, equal: false)
abstract class WalletDepositIntentModel with _$WalletDepositIntentModel {
  const factory WalletDepositIntentModel({
    required int id,
    required WalletModelNetwork network,
    required WalletModelToken token,
    required String address,
    required double expectedAmountUsd,
    required double receivedAmountUsd,
    @JsonKey(unknownEnumValue: WalletDepositIntentModelState.UNKNOWN)
    required WalletDepositIntentModelState state,
    required bool rejected,
    required int confirmations,
    required int confirmationsRequired,
    required double minDepositUsd,
    required String explorerTxUrl,
    required int expiresAt,
    required List<WalletDepositModel> deposits,
    required List<WalletDepositModel> unmatchedDeposits,
    required double balanceUsd,
    int? createdAt,
  }) = _WalletDepositIntentModel;

  factory WalletDepositIntentModel.fromJson(Map<String, dynamic> json) =>
      _$WalletDepositIntentModelFromJson(json);
}

/// Where an account stands in identity verification, over the wire.
enum WalletVerificationModelStatus {
  NOT_STARTED,
  DRAFT,
  IN_REVIEW,
  APPROVED,
  REJECTED,
}

/// Wire model for `GET /wallet/withdrawal-quote` — what a withdrawal would cost.
@Freezed(copyWith: false, equal: false)
abstract class WalletWithdrawalQuoteModel with _$WalletWithdrawalQuoteModel {
  const factory WalletWithdrawalQuoteModel({
    required WalletModelNetwork network,
    required bool withdrawalsEnabled,
    required double feeUsd,
    required double minAmountUsd,
    required double dailyLimitUsd,
    required double dailyRemainingUsd,
    required double availableUsd,
    required double maxAmountUsd,
    required bool valid,
    double? amountUsd,
    double? netAmountUsd,
    String? rejectionReason,

    /// The machine-readable refusal, where the server sent one.
    String? rejectionCode,
    @Default(false) bool verified,
    @Default(WalletVerificationModelStatus.NOT_STARTED)
    WalletVerificationModelStatus verificationStatus,
    @Default(false) bool verificationRequired,

    /// Absent — not null — while the allowance is not enforced. Their absence
    /// is what tells the client the rule is switched off.
    double? unverifiedAllowanceUsd,
    double? unverifiedUsedUsd,
    double? unverifiedRemainingUsd,

    /// Epoch millis of the next UTC midnight, when today's limit resets.
    int? dailyResetsAt,
  }) = _WalletWithdrawalQuoteModel;

  factory WalletWithdrawalQuoteModel.fromJson(Map<String, dynamic> json) =>
      _$WalletWithdrawalQuoteModelFromJson(json);
}

/// Request body for `POST /wallet/withdraw`.
@Freezed(copyWith: false, equal: false)
abstract class WalletWithdrawRequestModel with _$WalletWithdrawRequestModel {
  const factory WalletWithdrawRequestModel({
    required WalletModelNetwork network,
    required WalletModelToken token,
    required String toAddress,
    required double amount,

    /// Omitted entirely when the server is not asking for one.
    @JsonKey(includeIfNull: false) String? confirmationCode,

    /// Sent only when true, so an ordinary withdrawal's body is unchanged.
    @JsonKey(includeIfNull: false) bool? awaitVerification,
  }) = _WalletWithdrawRequestModel;

  factory WalletWithdrawRequestModel.fromJson(Map<String, dynamic> json) =>
      _$WalletWithdrawRequestModelFromJson(json);
}

/// One destination inside `GET /wallet/auto-withdrawal`'s `availableAddresses`.
@Freezed(copyWith: false, equal: false)
abstract class WalletPayoutAddressModel with _$WalletPayoutAddressModel {
  const factory WalletPayoutAddressModel({
    required WalletModelNetwork network,
    required WalletModelToken token,
    required String address,
  }) = _WalletPayoutAddressModel;

  factory WalletPayoutAddressModel.fromJson(Map<String, dynamic> json) =>
      _$WalletPayoutAddressModelFromJson(json);
}

/// Wire model for `GET /wallet/auto-withdrawal` / the response of
/// `PUT /wallet/auto-withdrawal`.
@Freezed(copyWith: false, equal: false)
abstract class WalletAutoWithdrawalModel with _$WalletAutoWithdrawalModel {
  const factory WalletAutoWithdrawalModel({
    required bool enabled,
    required double minThresholdUsd,
    required List<WalletPayoutAddressModel> availableAddresses,
    double? thresholdUsd,
    WalletModelNetwork? network,
    WalletModelToken? token,
    String? toAddress,
  }) = _WalletAutoWithdrawalModel;

  factory WalletAutoWithdrawalModel.fromJson(Map<String, dynamic> json) =>
      _$WalletAutoWithdrawalModelFromJson(json);
}

/// Request body for `PUT /wallet/auto-withdrawal`.
@Freezed(copyWith: false, equal: false)
abstract class WalletAutoWithdrawalRequestModel
    with _$WalletAutoWithdrawalRequestModel {
  const factory WalletAutoWithdrawalRequestModel({
    required bool enabled,
    required double thresholdUsd,
    required WalletModelNetwork network,
    required WalletModelToken token,
    required String toAddress,
  }) = _WalletAutoWithdrawalRequestModel;

  factory WalletAutoWithdrawalRequestModel.fromJson(
    Map<String, dynamic> json,
  ) => _$WalletAutoWithdrawalRequestModelFromJson(json);
}

/// Response of `POST /wallet/withdrawal-code`.
@Freezed(copyWith: false, equal: false)
abstract class WalletWithdrawalCodeModel with _$WalletWithdrawalCodeModel {
  const factory WalletWithdrawalCodeModel({
    required String sentTo,
    required int expiresAt,
    required int resendAvailableAt,
    required int codeLength,
    required int attemptsAllowed,
  }) = _WalletWithdrawalCodeModel;

  factory WalletWithdrawalCodeModel.fromJson(Map<String, dynamic> json) =>
      _$WalletWithdrawalCodeModelFromJson(json);
}
