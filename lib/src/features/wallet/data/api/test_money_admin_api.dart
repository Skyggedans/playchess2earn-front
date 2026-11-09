import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/wallet/data/models/test_money.dart';
import 'package:retrofit/retrofit.dart';

part 'test_money_admin_api.g.dart';

/// Test money for the stand (EG-709). ADMIN only on the server, and the route
/// exists there only while test credits are switched on: anywhere else every
/// call is a 403 or a 404, whatever this client shows.
@RestApi()
abstract class TestMoneyAdminApi {
  factory TestMoneyAdminApi(Dio dio, {String baseUrl}) = _TestMoneyAdminApi;

  @POST('/admin/test-money/credit')
  Future<TestMoneyBalanceModel> credit({
    @Body() required TestMoneyCreditRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
