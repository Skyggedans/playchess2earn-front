import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/wallet/data/api/bonus_api.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/bonus_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/bonus_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_bonus_balance_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bonus_provider.g.dart';

/// The bonuses are the player's own, so the call carries the JWT.
@riverpod
BonusRepository bonusRepository(Ref ref) => BonusRepositoryImpl(
  api: BonusApi(ref.watch(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetBonusBalanceUseCase getBonusBalanceUseCase(Ref ref) =>
    GetBonusBalanceUseCase(repository: ref.watch(bonusRepositoryProvider));

/// The signed-in player's bonus balance (EG-815), or null when it cannot be
/// read.
///
/// Null rather than an error: before the back ships `/bonuses` it is a 404,
/// and a wallet with no bonus card is what a player with no bonus sees
/// anyway — not a reason to put an error on the money page.
@riverpod
Future<BonusBalance?> bonusBalance(Ref ref) async {
  try {
    return await ref.watch(getBonusBalanceUseCaseProvider).call();
  } on Object {
    return null;
  }
}
