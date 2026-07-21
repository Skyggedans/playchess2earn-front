import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletWithdrawalsUseCase {
  const GetWalletWithdrawalsUseCase({required this._repository});

  final WalletRepository _repository;

  Future<List<WalletWithdrawal>> call() => _repository.getWithdrawals();
}
