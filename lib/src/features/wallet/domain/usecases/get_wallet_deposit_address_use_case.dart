import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletDepositAddressUseCase {
  const GetWalletDepositAddressUseCase({required this._repository});

  final WalletRepository _repository;

  Future<WalletDepositAddress> call({required WalletNetwork network}) =>
      _repository.getDepositAddress(network);
}
