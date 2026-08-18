import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class CreateWalletDepositIntentUseCase {
  const CreateWalletDepositIntentUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletDepositIntent> call({
    required WalletNetwork network,
    required WalletToken token,
    required double expectedAmountUsd,
  }) => _repository.createDepositIntent(
    network: network,
    token: token,
    expectedAmountUsd: expectedAmountUsd,
  );
}
