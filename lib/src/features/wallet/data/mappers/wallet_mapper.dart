import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/wallet/data/models/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import 'wallet_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<WalletBalanceModel, WalletBalance>(),
  MapType<WalletTransactionModel, WalletTransaction>(
    fields: [Field('createdAt', custom: WalletMapper.txCreatedAt)],
  ),
  MapType<WalletNetworkInfoModel, WalletNetworkInfo>(),
  MapType<WalletDepositAddressModel, WalletDepositAddress>(),
  MapType<WalletDepositLimitModel, WalletDepositLimit>(
    fields: [
      Field('resetsAt', custom: WalletMapper.limitResetsAt),
      Field('setAt', custom: WalletMapper.limitSetAt),
    ],
  ),
  MapType<WalletDepositModel, WalletDeposit>(
    fields: [Field('createdAt', custom: WalletMapper.depositCreatedAt)],
  ),
  MapType<WalletWithdrawalModel, WalletWithdrawal>(
    fields: [
      Field('createdAt', custom: WalletMapper.withdrawalCreatedAt),
      Field('submittedAt', custom: WalletMapper.withdrawalSubmittedAt),
      Field('isUnderReview', from: 'underReview'),
      Field('heldUntil', custom: WalletMapper.withdrawalHeldUntil),
      Field('approvedAt', custom: WalletMapper.withdrawalApprovedAt),
      Field('completedAt', custom: WalletMapper.withdrawalCompletedAt),
      Field('cancelledAt', custom: WalletMapper.withdrawalCancelledAt),
      Field('reviewStartedAt', custom: WalletMapper.withdrawalReviewStartedAt),
      Field('kycReleasedAt', custom: WalletMapper.withdrawalKycReleasedAt),
      Field('isCancellable', from: 'cancellable'),
    ],
  ),
  MapType<WalletDepositIntentModel, WalletDepositIntent>(
    fields: [
      Field('isRejected', from: 'rejected'),
      Field('expiresAt', custom: WalletMapper.intentExpiresAt),
      Field('createdAt', custom: WalletMapper.intentCreatedAt),
    ],
  ),
  MapType<WalletWithdrawalQuoteModel, WalletWithdrawalQuote>(
    fields: [
      Field('areWithdrawalsEnabled', from: 'withdrawalsEnabled'),
      Field('isValid', from: 'valid'),
      Field('isVerified', from: 'verified'),
      Field('isVerificationRequired', from: 'verificationRequired'),
      Field('dailyResetsAt', custom: WalletMapper.quoteDailyResetsAt),
    ],
  ),
  MapType<WalletWithdrawalCodeModel, WalletWithdrawalCode>(
    fields: [
      Field('expiresAt', custom: WalletMapper.codeExpiresAt),
      Field('resendAvailableAt', custom: WalletMapper.codeResendAvailableAt),
    ],
  ),
  MapType<WalletPayoutAddressModel, WalletPayoutAddress>(),
  MapType<WalletAutoWithdrawalModel, WalletAutoWithdrawal>(
    fields: [Field('isEnabled', from: 'enabled')],
  ),
], converters: _walletConverters)
class WalletMapper extends $WalletMapper {
  static DateTime limitResetsAt(WalletDepositLimitModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.resetsAt);

  static DateTime? limitSetAt(WalletDepositLimitModel model) =>
      _millis(model.setAt);

  static DateTime? txCreatedAt(WalletTransactionModel model) =>
      _millis(model.createdAt);

  static DateTime? depositCreatedAt(WalletDepositModel model) =>
      _millis(model.createdAt);

  static DateTime? withdrawalCreatedAt(WalletWithdrawalModel model) =>
      _millis(model.createdAt);

  static DateTime? withdrawalSubmittedAt(WalletWithdrawalModel model) =>
      _millis(model.submittedAt);

  static DateTime? withdrawalHeldUntil(WalletWithdrawalModel model) =>
      _millis(model.heldUntil);

  static DateTime? withdrawalApprovedAt(WalletWithdrawalModel model) =>
      _millis(model.approvedAt);

  static DateTime? withdrawalCompletedAt(WalletWithdrawalModel model) =>
      _millis(model.completedAt);

  static DateTime? withdrawalCancelledAt(WalletWithdrawalModel model) =>
      _millis(model.cancelledAt);

  static DateTime? withdrawalReviewStartedAt(WalletWithdrawalModel model) =>
      _millis(model.reviewStartedAt);

  static DateTime? withdrawalKycReleasedAt(WalletWithdrawalModel model) =>
      _millis(model.kycReleasedAt);

  static DateTime? quoteDailyResetsAt(WalletWithdrawalQuoteModel model) =>
      _millis(model.dailyResetsAt);

  static DateTime intentExpiresAt(WalletDepositIntentModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.expiresAt);

  static DateTime? intentCreatedAt(WalletDepositIntentModel model) =>
      _millis(model.createdAt);

  static DateTime codeExpiresAt(WalletWithdrawalCodeModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.expiresAt);

  static DateTime codeResendAvailableAt(WalletWithdrawalCodeModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.resendAvailableAt);

  static DateTime? _millis(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
}

const _walletConverters = [
  TypeConverter<WalletModelNetwork, WalletNetwork>(decodeWalletNetwork),
  TypeConverter<WalletModelToken, WalletToken>(decodeWalletToken),
  TypeConverter<WalletTransactionModelType, WalletTxType>(decodeWalletTxType),
  TypeConverter<WalletDepositModelStatus, WalletDepositStatus>(
    decodeWalletDepositStatus,
  ),
  TypeConverter<WalletWithdrawalModelStatus, WalletWithdrawalStatus>(
    decodeWalletWithdrawalStatus,
  ),
  TypeConverter<WalletWithdrawalModelFeeMode, WalletWithdrawalFeeMode>(
    decodeWalletWithdrawalFeeMode,
  ),
  TypeConverter<WalletDepositIntentModelState, WalletDepositIntentState>(
    decodeWalletDepositIntentState,
  ),
  TypeConverter<WalletVerificationModelStatus, WalletVerificationStatus>(
    decodeWalletVerificationStatus,
  ),
];

WalletVerificationStatus decodeWalletVerificationStatus(
  WalletVerificationModelStatus wire,
) => switch (wire) {
  .NOT_STARTED => .notStarted,
  .DRAFT => .draft,
  .IN_REVIEW => .inReview,
  .APPROVED => .approved,
  .REJECTED => .rejected,
};

WalletNetwork decodeWalletNetwork(WalletModelNetwork wire) => switch (wire) {
  .ETH => .eth,
  .TRX => .trx,
};

WalletToken decodeWalletToken(WalletModelToken wire) => switch (wire) {
  .USDT => .usdt,
  .USDC => .usdc,
};

WalletTxType decodeWalletTxType(WalletTransactionModelType wire) =>
    switch (wire) {
      .CRYPTO_DEPOSIT => .cryptoDeposit,
      .CRYPTO_WITHDRAWAL => .cryptoWithdrawal,
      .FIAT_DEPOSIT => .fiatDeposit,
      .FIAT_WITHDRAWAL => .fiatWithdrawal,
      .GAME_RESERVE => .gameReserve,
      .GAME_RESERVE_RELEASE => .gameReserveRelease,
      .GAME_WIN => .gameWin,
      .GAME_LOSS => .gameLoss,
      .COMMISSION => .commission,
      .REFERRAL_BONUS => .referralBonus,
      .ADJUSTMENT => .adjustment,
      .CANCEL_PENALTY => .cancelPenalty,
      .FAIRPLAY_CLAWBACK_RETURN => .fairPlayClawbackReturn,
      .MODERATOR_FEE => .moderatorFee,
      .AI_ANALYSIS_PURCHASE => .aiAnalysisPurchase,
      .UNKNOWN => .unknown,
    };

WalletDepositStatus decodeWalletDepositStatus(WalletDepositModelStatus wire) =>
    switch (wire) {
      .DETECTED => .detected,
      .CONFIRMED => .confirmed,
      .CREDITED => .credited,
      .SWEEPING => .sweeping,
      .SWEPT => .swept,
      .FAILED => .failed,
    };

WalletWithdrawalStatus decodeWalletWithdrawalStatus(
  WalletWithdrawalModelStatus wire,
) => switch (wire) {
  .REQUESTED => .requested,
  .APPROVED => .approved,
  .PROCESSING => .processing,
  .COMPLETED => .completed,
  .REJECTED => .rejected,
  .FAILED => .failed,
  .CANCELLED => .cancelled,
  .AWAITING_KYC => .awaitingKyc,
  .UNKNOWN => .unknown,
};

WalletWithdrawalFeeMode decodeWalletWithdrawalFeeMode(
  WalletWithdrawalModelFeeMode wire,
) => switch (wire) {
  .ADDED => .added,
  .DEDUCTED => .deducted,
};

WalletDepositIntentState decodeWalletDepositIntentState(
  WalletDepositIntentModelState wire,
) => switch (wire) {
  .AWAITING => .awaiting,
  .DETECTED => .detected,
  .PARTIAL => .partial,
  .MATCHED => .matched,
  .OVERPAID => .overpaid,
  .EXPIRED => .expired,
  .CANCELLED => .cancelled,
  .SUPERSEDED => .superseded,
  .REJECTED => .rejected,
  .UNKNOWN => .unknown,
};

/// Reverse of [decodeWalletNetwork] — used for the deposit-address query and the
/// withdraw request body.
WalletModelNetwork encodeWalletNetwork(WalletNetwork network) =>
    switch (network) {
      .eth => .ETH,
      .trx => .TRX,
    };

WalletModelToken encodeWalletToken(WalletToken token) => switch (token) {
  .usdt => .USDT,
  .usdc => .USDC,
};

WalletBalance walletBalanceModelToEntity(WalletBalanceModel source) =>
    WalletMapper().convert<WalletBalanceModel, WalletBalance>(source);

WalletTransaction walletTransactionModelToEntity(
  WalletTransactionModel source,
) => WalletMapper().convert<WalletTransactionModel, WalletTransaction>(source);

WalletNetworkInfo walletNetworkInfoModelToEntity(
  WalletNetworkInfoModel source,
) => WalletMapper().convert<WalletNetworkInfoModel, WalletNetworkInfo>(source);

WalletDepositAddress walletDepositAddressModelToEntity(
  WalletDepositAddressModel source,
) => WalletMapper().convert<WalletDepositAddressModel, WalletDepositAddress>(
  source,
);

WalletDeposit walletDepositModelToEntity(WalletDepositModel source) =>
    WalletMapper().convert<WalletDepositModel, WalletDeposit>(source);

WalletWithdrawal walletWithdrawalModelToEntity(WalletWithdrawalModel source) =>
    WalletMapper().convert<WalletWithdrawalModel, WalletWithdrawal>(source);

WalletWithdrawalCode walletWithdrawalCodeModelToEntity(
  WalletWithdrawalCodeModel source,
) => WalletMapper().convert<WalletWithdrawalCodeModel, WalletWithdrawalCode>(
  source,
);

WalletDepositIntent walletDepositIntentModelToEntity(
  WalletDepositIntentModel source,
) => WalletMapper().convert<WalletDepositIntentModel, WalletDepositIntent>(
  source,
);

WalletWithdrawalQuote walletWithdrawalQuoteModelToEntity(
  WalletWithdrawalQuoteModel source,
) => WalletMapper().convert<WalletWithdrawalQuoteModel, WalletWithdrawalQuote>(
  source,
);

WalletAutoWithdrawal walletAutoWithdrawalModelToEntity(
  WalletAutoWithdrawalModel source,
) => WalletMapper().convert<WalletAutoWithdrawalModel, WalletAutoWithdrawal>(
  source,
);
