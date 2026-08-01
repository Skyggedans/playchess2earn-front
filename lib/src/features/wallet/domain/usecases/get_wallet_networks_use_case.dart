import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';

class GetWalletNetworksUseCase {
  const GetWalletNetworksUseCase({required this._repository});

  final WalletRepository _repository;

  Future<List<WalletNetworkInfo>> call() => _repository.getNetworks();
}
