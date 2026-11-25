import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/wallet/data/api/network_mode_api.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/network_mode_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/network_mode.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/network_mode_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_wallet_network_mode_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'network_mode_provider.g.dart';

/// Public, so the plain client: the ribbon shows to a signed-out visitor too.
@Riverpod(keepAlive: true)
NetworkModeRepository networkModeRepository(Ref ref) =>
    NetworkModeRepositoryImpl(
      api: NetworkModeApi(ref.watch(dioProvider), baseUrl: AppConfig.baseurl),
    );

@Riverpod(keepAlive: true)
GetWalletNetworkModeUseCase getWalletNetworkModeUseCase(Ref ref) =>
    GetWalletNetworkModeUseCase(
      repository: ref.watch(networkModeRepositoryProvider),
    );

/// Which money this deployment's chains carry (EG-852), asked once per
/// session: it changes only with a deploy.
///
/// Never an error. A server from before `GET /crypto/network` answers 404, and
/// one that cannot be reached answers nothing; both read as off, which is what
/// the real site is, so no failure can put the test ribbon on it.
@Riverpod(keepAlive: true)
Future<WalletNetworkMode> walletNetworkMode(Ref ref) async {
  try {
    return await ref.watch(getWalletNetworkModeUseCaseProvider).call();
  } on Object {
    return .off;
  }
}
