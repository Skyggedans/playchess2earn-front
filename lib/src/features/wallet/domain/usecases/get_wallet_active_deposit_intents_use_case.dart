import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletActiveDepositIntentsUseCase {
  const GetWalletActiveDepositIntentsUseCase({required this._repository});

  final WalletRepository _repository;

  Future<List<WalletDepositIntent>> call() =>
      _repository.getActiveDepositIntents();
}
