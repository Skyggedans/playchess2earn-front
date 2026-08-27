import 'package:playchess2earn/src/features/wallet/data/api/wallet_api.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/wallet_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl({required this._api});

  final WalletApi _api;

  @override
  Future<WalletBalance> getBalance() async {
    final model = await _api.getBalance();

    return walletBalanceModelToEntity(model);
  }

  @override
  Future<List<WalletTransaction>> getTransactions() async {
    final models = await _api.getTransactions();

    return models.map(walletTransactionModelToEntity).toList();
  }

  @override
  Future<List<WalletNetworkInfo>> getNetworks() async {
    final models = await _api.getNetworks();

    return models.map(walletNetworkInfoModelToEntity).toList();
  }

  @override
  Future<WalletDepositAddress> getDepositAddress(WalletNetwork network) async {
    final model = await _api.getDepositAddress(
      network: encodeWalletNetwork(network).name,
    );

    return walletDepositAddressModelToEntity(model);
  }

  @override
  Future<List<WalletDeposit>> getDeposits() async {
    final models = await _api.getDeposits();

    return models.map(walletDepositModelToEntity).toList();
  }

  @override
  Future<List<WalletWithdrawal>> getWithdrawals() async {
    final models = await _api.getWithdrawals();

    return models.map(walletWithdrawalModelToEntity).toList();
  }

  @override
  Future<WalletDepositIntent> createDepositIntent({
    required WalletNetwork network,
    required WalletToken token,
    required double expectedAmountUsd,
  }) async {
    final model = await _api.createDepositIntent(
      request: WalletDepositIntentRequestModel(
        network: encodeWalletNetwork(network),
        token: encodeWalletToken(token),
        expectedAmountUsd: expectedAmountUsd,
      ),
    );

    return walletDepositIntentModelToEntity(model);
  }

  @override
  Future<List<WalletDepositIntent>> getActiveDepositIntents() async {
    final models = await _api.getActiveDepositIntents();

    return models.map(walletDepositIntentModelToEntity).toList();
  }

  @override
  Future<WalletDepositIntent> getDepositIntent(int id) async {
    final model = await _api.getDepositIntent(id: id);

    return walletDepositIntentModelToEntity(model);
  }

  @override
  Future<WalletDepositIntent> cancelDepositIntent(int id) async {
    final model = await _api.cancelDepositIntent(id: id);

    return walletDepositIntentModelToEntity(model);
  }

  @override
  Future<WalletWithdrawalQuote> getWithdrawalQuote({
    required WalletNetwork network,
    double? amount,
  }) async {
    final model = await _api.getWithdrawalQuote(
      network: encodeWalletNetwork(network).name,
      amount: amount,
    );

    return walletWithdrawalQuoteModelToEntity(model);
  }

  @override
  Future<WalletWithdrawalCode> requestWithdrawalCode({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
  }) async {
    final model = await _api.requestWithdrawalCode(
      WalletWithdrawRequestModel(
        network: encodeWalletNetwork(network),
        token: encodeWalletToken(token),
        toAddress: toAddress,
        amount: amount,
      ),
    );

    return walletWithdrawalCodeModelToEntity(model);
  }

  @override
  Future<WalletWithdrawal> withdraw({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    String? confirmationCode,
  }) async {
    final model = await _api.withdraw(
      request: WalletWithdrawRequestModel(
        network: encodeWalletNetwork(network),
        token: encodeWalletToken(token),
        toAddress: toAddress,
        amount: amount,
        confirmationCode: confirmationCode,
      ),
    );

    return walletWithdrawalModelToEntity(model);
  }

  @override
  Future<WalletAutoWithdrawal> getAutoWithdrawal() async =>
      walletAutoWithdrawalModelToEntity(await _api.getAutoWithdrawal());

  @override
  Future<WalletAutoWithdrawal> saveAutoWithdrawal({
    required bool isEnabled,
    required double thresholdUsd,
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
  }) async => walletAutoWithdrawalModelToEntity(
    await _api.saveAutoWithdrawal(
      request: WalletAutoWithdrawalRequestModel(
        enabled: isEnabled,
        thresholdUsd: thresholdUsd,
        network: encodeWalletNetwork(network),
        token: encodeWalletToken(token),
        toAddress: toAddress,
      ),
    ),
  );
}
