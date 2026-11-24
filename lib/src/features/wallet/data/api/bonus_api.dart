import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/wallet/data/models/bonus.dart';
import 'package:retrofit/retrofit.dart';

part 'bonus_api.g.dart';

/// The bonus balance a promotion's cash prizes land on (EG-815).
@RestApi()
abstract class BonusApi {
  factory BonusApi(Dio dio, {String baseUrl}) = _BonusApi;

  @GET('/bonuses')
  Future<BonusBalanceModel> getBalance();
}
