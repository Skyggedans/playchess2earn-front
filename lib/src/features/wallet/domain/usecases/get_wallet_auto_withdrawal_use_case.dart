import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletAutoWithdrawalUseCase {
  const GetWalletAutoWithdrawalUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletAutoWithdrawal> call() => _repository.getAutoWithdrawal();
}
