import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletTransactionsUseCase {
  const GetWalletTransactionsUseCase({required this._repository});

  final WalletRepository _repository;

  Future<List<WalletTransaction>> call() => _repository.getTransactions();
}
