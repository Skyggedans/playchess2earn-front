import 'package:playchess2earn/src/features/wallet/data/api/network_mode_api.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/network_mode_mapper.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/network_mode.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/network_mode_repository.dart';

class NetworkModeRepositoryImpl implements NetworkModeRepository {
  NetworkModeRepositoryImpl({required this._api});

  final NetworkModeApi _api;

  @override
  Future<WalletNetworkMode> getMode() async {
    final model = await _api.getMode();

    return walletNetworkModeFromModel(model);
  }
}
