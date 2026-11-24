import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/bonus_repository.dart';

class GetBonusBalanceUseCase {
  const GetBonusBalanceUseCase({required this._repository});

  final BonusRepository _repository;

  Future<BonusBalance> call() => _repository.getBalance();
}
