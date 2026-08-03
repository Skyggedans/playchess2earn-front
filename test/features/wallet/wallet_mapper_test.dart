import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/wallet_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/wallet_format.dart';

void main() {
  test(
    'transaction model maps the type and turns epoch millis into a DateTime',
    () {
      const model = WalletTransactionModel(
        type: .GAME_WIN,
        amount: 17,
        balanceAfter: 27,
        referenceType: 'LobbyGame',
        referenceId: 'lobby-1',
        createdAt: 1735689600000,
      );

      final entity = walletTransactionModelToEntity(model);

      expect(entity.type, WalletTxType.gameWin);
      expect(entity.amount, 17);
      expect(entity.balanceAfter, 27);
      expect(
        entity.createdAt,
        DateTime.fromMillisecondsSinceEpoch(1735689600000),
      );
    },
  );

  test('transaction model maps a referral bonus type', () {
    const model = WalletTransactionModel(
      type: .REFERRAL_BONUS,
      amount: 5,
      balanceAfter: 5,
      referenceType: 'Referral',
      referenceId: '42',
      createdAt: 1735689600000,
    );

    final entity = walletTransactionModelToEntity(model);

    expect(entity.type, WalletTxType.referralBonus);
  });

  test('deposit model maps network, token and status', () {
    const model = WalletDepositModel(
      network: .TRX,
      token: .USDT,
      amount: 10.12,
      amountUsd: 10.12,
      status: .CREDITED,
      txHash: '0xabc',
      confirmations: 20,
    );

    final entity = walletDepositModelToEntity(model);

    expect(entity.network, WalletNetwork.trx);
    expect(entity.token, WalletToken.usdt);
    expect(entity.status, WalletDepositStatus.credited);
    expect(entity.confirmations, 20);
  });

  test('withdrawal model maps status and a null createdAt stays null', () {
    const model = WalletWithdrawalModel(
      id: 5,
      network: .ETH,
      token: .USDC,
      toAddress: '0xdest',
      amount: 50,
      feeUsd: 1,
      totalChargeUsd: 51,
      status: .PROCESSING,
    );

    final entity = walletWithdrawalModelToEntity(model);

    expect(entity.network, WalletNetwork.eth);
    expect(entity.status, WalletWithdrawalStatus.processing);
    expect(entity.createdAt, isNull);
  });

  test('a movement type this build does not know decodes as unknown', () {
    final model = WalletTransactionModel.fromJson(const {
      'type': 'PUZZLE_WIN',
      'amount': 19.0,
      'balanceAfter': 144.0,
      'referenceType': 'PuzzleSession',
      'referenceId': 'pz-1',
      'createdAt': 1735689600000,
    });

    expect(model.type, WalletTransactionModelType.UNKNOWN);
    expect(walletTransactionModelToEntity(model).type, WalletTxType.unknown);
  });

  test('encode reverses the wire enums for the request body', () {
    expect(encodeWalletNetwork(WalletNetwork.trx), WalletModelNetwork.TRX);
    expect(encodeWalletToken(WalletToken.usdc), WalletModelToken.USDC);
  });

  test('format helpers render signed amounts and short hashes', () {
    expect(walletSignedAmount(17), r'+$17.00');
    expect(walletSignedAmount(-5), r'−$5.00');
    expect(walletAmount(-5), r'$5.00');
    expect(walletShortHash('0xabc1234567890def'), '0xabc1…0def');
    expect(walletShortHash(null), '—');
  });
}
