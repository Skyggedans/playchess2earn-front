import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/wallet/data/models/wallet.dart';
import 'package:retrofit/retrofit.dart';

part 'wallet_api.g.dart';

@RestApi()
abstract class WalletApi {
  factory WalletApi(Dio dio, {String baseUrl}) = _WalletApi;

  @GET('/wallet/balance')
  Future<WalletBalanceModel> getBalance({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/transactions')
  Future<List<WalletTransactionModel>> getTransactions({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/networks')
  Future<List<WalletNetworkInfoModel>> getNetworks({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/deposit-address')
  Future<WalletDepositAddressModel> getDepositAddress({
    @Query('network') required String network,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/deposits')
  Future<List<WalletDepositModel>> getDeposits({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/withdrawals')
  Future<List<WalletWithdrawalModel>> getWithdrawals({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/withdrawal-quote')
  Future<WalletWithdrawalQuoteModel> getWithdrawalQuote({
    @Query('network') required String network,
    @Query('amount') double? amount,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/wallet/withdraw')
  Future<WalletWithdrawalModel> withdraw({
    @Body() required WalletWithdrawRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
