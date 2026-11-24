import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';

abstract interface class BonusRepository {
  Future<BonusBalance> getBalance();
}
