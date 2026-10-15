import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

abstract interface class WalletRepository {
  Future<WalletBalance> getBalance();

  Future<List<WalletTransaction>> getTransactions();

  Future<List<WalletNetworkInfo>> getNetworks();

  Future<WalletDepositAddress> getDepositAddress(WalletNetwork network);

  Future<List<WalletDeposit>> getDeposits();

  Future<List<WalletWithdrawal>> getWithdrawals();

  Future<WalletDepositIntent> createDepositIntent({
    required WalletNetwork network,
    required WalletToken token,
    required double expectedAmountUsd,
  });

  Future<List<WalletDepositIntent>> getActiveDepositIntents();

  Future<WalletDepositIntent> getDepositIntent(int id);

  Future<WalletDepositIntent> cancelDepositIntent(int id);

  Future<WalletWithdrawalQuote> getWithdrawalQuote({
    required WalletNetwork network,
    double? amount,
  });

  /// Asks the server to e-mail a code for this exact withdrawal.
  Future<WalletWithdrawalCode> requestWithdrawalCode({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    bool awaitVerification = false,
  });

  Future<WalletWithdrawal> withdraw({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    String? confirmationCode,
    bool awaitVerification = false,
  });

  /// Cancels a withdrawal that has not gone out yet. Throws
  /// `WithdrawalNotCancellableException` when it is past that.
  Future<WalletWithdrawal> cancelWithdrawal(int id);

  Future<WalletAutoWithdrawal> getAutoWithdrawal();

  Future<WalletAutoWithdrawal> saveAutoWithdrawal({
    required bool isEnabled,
    required double thresholdUsd,
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
  });
}
