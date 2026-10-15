import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class CancelWalletWithdrawalUseCase {
  const CancelWalletWithdrawalUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletWithdrawal> call({required int id}) =>
      _repository.cancelWithdrawal(id);
}
