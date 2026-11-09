import 'package:playchess2earn/src/features/wallet/domain/repositories/test_money_admin_repository.dart';

class CreditTestMoneyUseCase {
  const CreditTestMoneyUseCase({required this._repository});

  final TestMoneyAdminRepository _repository;

  /// The account's available balance after the credit.
  Future<double> call({required String nickname, required double amountUsd}) =>
      _repository.credit(nickname: nickname, amountUsd: amountUsd);
}
