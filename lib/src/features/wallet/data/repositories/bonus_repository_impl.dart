import 'package:playchess2earn/src/features/wallet/data/api/bonus_api.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/bonus_mapper.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/bonus_repository.dart';

class BonusRepositoryImpl implements BonusRepository {
  BonusRepositoryImpl({required this._api});

  final BonusApi _api;

  @override
  Future<BonusBalance> getBalance() async {
    final model = await _api.getBalance();

    return bonusBalanceModelToEntity(model);
  }
}
