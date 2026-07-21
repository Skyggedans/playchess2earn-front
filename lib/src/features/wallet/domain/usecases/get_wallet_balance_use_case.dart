import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletBalanceUseCase {
  const GetWalletBalanceUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletBalance> call() => _repository.getBalance();
}
