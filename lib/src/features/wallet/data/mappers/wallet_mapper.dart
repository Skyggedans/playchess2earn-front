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
  MapType<WalletDepositModel, WalletDeposit>(
    fields: [Field('createdAt', custom: WalletMapper.depositCreatedAt)],
  ),
  MapType<WalletWithdrawalModel, WalletWithdrawal>(
    fields: [Field('createdAt', custom: WalletMapper.withdrawalCreatedAt)],
  ),
], converters: _walletConverters)
class WalletMapper extends $WalletMapper {
  static DateTime? txCreatedAt(WalletTransactionModel model) =>
      _millis(model.createdAt);

  static DateTime? depositCreatedAt(WalletDepositModel model) =>
      _millis(model.createdAt);

  static DateTime? withdrawalCreatedAt(WalletWithdrawalModel model) =>
      _millis(model.createdAt);

  static DateTime? _millis(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value);
}

const _walletConverters = [
  TypeConverter<WalletNetworkModel, WalletNetwork>(decodeWalletNetwork),
  TypeConverter<WalletTokenModel, WalletToken>(decodeWalletToken),
  TypeConverter<WalletTxTypeModel, WalletTxType>(decodeWalletTxType),
  TypeConverter<WalletDepositStatusModel, WalletDepositStatus>(
    decodeWalletDepositStatus,
  ),
  TypeConverter<WalletWithdrawalStatusModel, WalletWithdrawalStatus>(
    decodeWalletWithdrawalStatus,
  ),
];

WalletNetwork decodeWalletNetwork(WalletNetworkModel wire) => switch (wire) {
  .ETH => .eth,
  .TRX => .trx,
};

WalletToken decodeWalletToken(WalletTokenModel wire) => switch (wire) {
  .USDT => .usdt,
  .USDC => .usdc,
};

WalletTxType decodeWalletTxType(WalletTxTypeModel wire) => switch (wire) {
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
  .UNKNOWN => .unknown,
};

WalletDepositStatus decodeWalletDepositStatus(WalletDepositStatusModel wire) =>
    switch (wire) {
      .DETECTED => .detected,
      .CONFIRMED => .confirmed,
      .CREDITED => .credited,
      .SWEEPING => .sweeping,
      .SWEPT => .swept,
      .FAILED => .failed,
    };

WalletWithdrawalStatus decodeWalletWithdrawalStatus(
  WalletWithdrawalStatusModel wire,
) => switch (wire) {
  .REQUESTED => .requested,
  .APPROVED => .approved,
  .PROCESSING => .processing,
  .COMPLETED => .completed,
  .REJECTED => .rejected,
  .FAILED => .failed,
};

/// Reverse of [decodeWalletNetwork] — used for the deposit-address query and the
/// withdraw request body.
WalletNetworkModel encodeWalletNetwork(WalletNetwork network) =>
    switch (network) {
      .eth => .ETH,
      .trx => .TRX,
    };

WalletTokenModel encodeWalletToken(WalletToken token) => switch (token) {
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
