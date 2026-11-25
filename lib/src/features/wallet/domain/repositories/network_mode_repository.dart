import 'package:playchess2earn/src/features/wallet/domain/entities/network_mode.dart';

abstract interface class NetworkModeRepository {
  Future<WalletNetworkMode> getMode();
}
