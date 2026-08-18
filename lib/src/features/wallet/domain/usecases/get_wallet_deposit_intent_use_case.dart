import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletDepositIntentUseCase {
  const GetWalletDepositIntentUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletDepositIntent> call({required int id}) =>
      _repository.getDepositIntent(id);
}
