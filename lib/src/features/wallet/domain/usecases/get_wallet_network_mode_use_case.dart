import 'package:playchess2earn/src/features/wallet/domain/entities/network_mode.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/network_mode_repository.dart';

class GetWalletNetworkModeUseCase {
  const GetWalletNetworkModeUseCase({required this._repository});

  final NetworkModeRepository _repository;

  Future<WalletNetworkMode> call() => _repository.getMode();
}
