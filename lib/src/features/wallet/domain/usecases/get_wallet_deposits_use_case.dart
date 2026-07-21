import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletDepositsUseCase {
  const GetWalletDepositsUseCase({required this._repository});

  final WalletRepository _repository;

  Future<List<WalletDeposit>> call() => _repository.getDeposits();
}
