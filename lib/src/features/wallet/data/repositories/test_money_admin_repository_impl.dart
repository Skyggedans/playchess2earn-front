import 'package:playchess2earn/src/features/wallet/data/api/test_money_admin_api.dart';
import 'package:playchess2earn/src/features/wallet/data/models/test_money.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/test_money_admin_repository.dart';

class TestMoneyAdminRepositoryImpl implements TestMoneyAdminRepository {
  const TestMoneyAdminRepositoryImpl({required this._api});

  final TestMoneyAdminApi _api;

  @override
  Future<double> credit({
    required String nickname,
    required double amountUsd,
  }) async {
    final balance = await _api.credit(
      request: TestMoneyCreditRequestModel(
        nickname: nickname,
        amountUsd: amountUsd,
      ),
    );

    return balance.availableUsd;
  }
}
