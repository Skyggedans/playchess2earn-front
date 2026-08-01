// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'wallet.freezed.dart';
part 'wallet.g.dart';

/// Mirrors the backend `CryptoNetwork`.
enum WalletNetworkModel { ETH, TRX }

/// Mirrors the backend `CryptoToken`.
enum WalletTokenModel { USDT, USDC }

/// Mirrors the backend `BalanceTxType`.
///
/// [UNKNOWN] is client-only: the backend enum grows independently of app
/// releases, so an unrecognised wire value decodes here instead of throwing and
/// taking the whole transactions list down on an already-shipped client.
enum WalletTxTypeModel {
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
  UNKNOWN,
}

/// Mirrors the backend `CryptoDepositStatus`.
enum WalletDepositStatusModel {
  DETECTED,
  CONFIRMED,
  CREDITED,
  SWEEPING,
  SWEPT,
  FAILED,
}

/// Mirrors the backend `CryptoWithdrawalStatus`.
enum WalletWithdrawalStatusModel {
  REQUESTED,
  APPROVED,
  PROCESSING,
  COMPLETED,
  REJECTED,
  FAILED,
}

/// Wire model for `GET /wallet/balance`.
@Freezed(copyWith: false, equal: false)
abstract class WalletBalanceModel with _$WalletBalanceModel {
  const factory WalletBalanceModel({
    required double availableUsd,
    required double pendingUsd,
    required String currency,
  }) = _WalletBalanceModel;

  factory WalletBalanceModel.fromJson(Map<String, dynamic> json) =>
      _$WalletBalanceModelFromJson(json);
}

/// One ledger movement — `GET /wallet/transactions`. `createdAt` is epoch millis.
@Freezed(copyWith: false, equal: false)
abstract class WalletTransactionModel with _$WalletTransactionModel {
  const factory WalletTransactionModel({
    @JsonKey(unknownEnumValue: WalletTxTypeModel.UNKNOWN)
    required WalletTxTypeModel type,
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
    required WalletNetworkModel network,
    required List<WalletTokenModel> supportedTokens,
    required int confirmationsRequired,
  }) = _WalletNetworkInfoModel;

  factory WalletNetworkInfoModel.fromJson(Map<String, dynamic> json) =>
      _$WalletNetworkInfoModelFromJson(json);
}

/// Wire model for `GET /wallet/deposit-address`.
@Freezed(copyWith: false, equal: false)
abstract class WalletDepositAddressModel with _$WalletDepositAddressModel {
  const factory WalletDepositAddressModel({
    required WalletNetworkModel network,
    required String address,
    required List<WalletTokenModel> supportedTokens,
    required int confirmationsRequired,
  }) = _WalletDepositAddressModel;

  factory WalletDepositAddressModel.fromJson(Map<String, dynamic> json) =>
      _$WalletDepositAddressModelFromJson(json);
}

/// One inbound deposit — `GET /wallet/deposits`. `createdAt` is epoch millis.
@Freezed(copyWith: false, equal: false)
abstract class WalletDepositModel with _$WalletDepositModel {
  const factory WalletDepositModel({
    required WalletNetworkModel network,
    required WalletTokenModel token,
    required double amount,
    required double amountUsd,
    required WalletDepositStatusModel status,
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
    required WalletNetworkModel network,
    required WalletTokenModel token,
    required String toAddress,
    required double amount,
    required double feeUsd,
    required double totalChargeUsd,
    required WalletWithdrawalStatusModel status,
    String? txHash,
    String? rejectionReason,
    int? createdAt,
  }) = _WalletWithdrawalModel;

  factory WalletWithdrawalModel.fromJson(Map<String, dynamic> json) =>
      _$WalletWithdrawalModelFromJson(json);
}

/// Request body for `POST /wallet/withdraw`.
@Freezed(copyWith: false, equal: false)
abstract class WalletWithdrawRequestModel with _$WalletWithdrawRequestModel {
  const factory WalletWithdrawRequestModel({
    required WalletNetworkModel network,
    required WalletTokenModel token,
    required String toAddress,
    required double amount,
  }) = _WalletWithdrawRequestModel;

  factory WalletWithdrawRequestModel.fromJson(Map<String, dynamic> json) =>
      _$WalletWithdrawRequestModelFromJson(json);
}
