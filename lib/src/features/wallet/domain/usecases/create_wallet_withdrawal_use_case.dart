import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class CreateWalletWithdrawalUseCase {
  const CreateWalletWithdrawalUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletWithdrawal> call({
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
    required double amount,
    String? confirmationCode,
    bool awaitVerification = false,
  }) => _repository.withdraw(
    network: network,
    token: token,
    toAddress: toAddress,
    amount: amount,
    confirmationCode: confirmationCode,
    awaitVerification: awaitVerification,
  );
}
