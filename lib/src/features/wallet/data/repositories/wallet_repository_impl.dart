import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/wallet/data/api/wallet_api.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/wallet_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/withdrawal_code_refusal.dart';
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
    bool awaitVerification = false,
  }) async {
    try {
      final model = await _api.requestWithdrawalCode(
        WalletWithdrawRequestModel(
          network: encodeWalletNetwork(network),
          token: encodeWalletToken(token),
          toAddress: toAddress,
          amount: amount,
          awaitVerification: awaitVerification ? true : null,
        ),
      );

      return walletWithdrawalCodeModelToEntity(model);
    } on DioException catch (error) {
      // A server with the confirmation switched off, or one that predates it,
      // answers 404 or 503. Only those mean "no code step": any other failure
      // is a failure, or the summary would open without a code the server
      // then asks for.
      final status = error.response?.statusCode;

      if (status == 404 || status == 503) {
        throw const WithdrawalCodeNotOfferedException();
      }

      if (_errorCode(error) == 'WITHDRAWAL_AWAITING_KYC') {
        throw const WithdrawalAwaitingKycException();
      }

      final refusal = _codeRefusal(error);

      if (refusal != null) throw WithdrawalCodeException(refusal);

      rethrow;
    }
  }

  @override
  Future<WalletWithdrawal> withdraw({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    String? confirmationCode,
    bool awaitVerification = false,
  }) async {
    try {
      final model = await _api.withdraw(
        request: WalletWithdrawRequestModel(
          network: encodeWalletNetwork(network),
          token: encodeWalletToken(token),
          toAddress: toAddress,
          amount: amount,
          confirmationCode: confirmationCode,
          awaitVerification: awaitVerification ? true : null,
        ),
      );

      return walletWithdrawalModelToEntity(model);
    } on DioException catch (error) {
      if (_errorCode(error) == 'WITHDRAWAL_AWAITING_KYC') {
        throw const WithdrawalAwaitingKycException();
      }

      final refusal = _codeRefusal(error);

      if (refusal != null) throw WithdrawalCodeException(refusal);

      rethrow;
    }
  }

  @override
  Future<WalletWithdrawal> cancelWithdrawal(int id) async {
    try {
      final model = await _api.cancelWithdrawal(id);

      return walletWithdrawalModelToEntity(model);
    } on DioException catch (error) {
      if (_errorCode(error) == 'WITHDRAWAL_NOT_CANCELLABLE') {
        throw const WithdrawalNotCancellableException();
      }

      rethrow;
    }
  }

  /// The `error` code of a refusal body, null when there is none.
  String? _errorCode(DioException error) {
    final data = error.response?.data;

    if (data is! Map<String, dynamic>) return null;

    final code = data['error'];

    return code is String ? code : null;
  }

  /// The server's machine-readable refusal, when it is one about the code.
  ///
  /// Read from the code and never from the message: each of these has its own
  /// way out, and matching on English would break on a reword.
  WithdrawalCodeRefusal? _codeRefusal(DioException error) {
    return switch (_errorCode(error)) {
      'WITHDRAWAL_CODE_REQUIRED' => WithdrawalCodeRefusal.required,
      'WITHDRAWAL_CODE_INVALID' => WithdrawalCodeRefusal.invalid,
      'WITHDRAWAL_CODE_EXPIRED' => WithdrawalCodeRefusal.expired,
      'WITHDRAWAL_CODE_THROTTLED' => WithdrawalCodeRefusal.throttled,
      _ => null,
    };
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
