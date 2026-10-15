import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class RequestWalletWithdrawalCodeUseCase {
  const RequestWalletWithdrawalCodeUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletWithdrawalCode> call({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    bool awaitVerification = false,
  }) => _repository.requestWithdrawalCode(
    network: network,
    token: token,
    toAddress: toAddress,
    amount: amount,
    awaitVerification: awaitVerification,
  );
}
