/// Test money for the stand (EG-709).
abstract interface class TestMoneyAdminRepository {
  /// Credits [amountUsd] to [nickname]'s balance and answers what is now
  /// available to it.
  Future<double> credit({required String nickname, required double amountUsd});
}
