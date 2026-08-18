import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class SaveWalletAutoWithdrawalUseCase {
  const SaveWalletAutoWithdrawalUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletAutoWithdrawal> call({
    required bool isEnabled,
    required double thresholdUsd,
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
  }) => _repository.saveAutoWithdrawal(
    isEnabled: isEnabled,
    thresholdUsd: thresholdUsd,
    network: network,
    token: token,
    toAddress: toAddress,
  );
}
