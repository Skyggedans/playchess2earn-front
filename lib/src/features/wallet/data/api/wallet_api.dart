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

  @POST('/wallet/deposit-intents')
  Future<WalletDepositIntentModel> createDepositIntent({
    @Body() required WalletDepositIntentRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/deposit-intents')
  Future<List<WalletDepositIntentModel>> getActiveDepositIntents({
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/deposit-intents/{id}')
  Future<WalletDepositIntentModel> getDepositIntent({
    @Path('id') required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/wallet/deposit-intents/{id}/cancel')
  Future<WalletDepositIntentModel> cancelDepositIntent({
    @Path('id') required int id,
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/withdrawal-quote')
  Future<WalletWithdrawalQuoteModel> getWithdrawalQuote({
    @Query('network') required String network,
    @Query('amount') double? amount,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Asks the server to e-mail a code for this exact withdrawal.
  ///
  /// The body is the withdrawal itself because the code is bound to it: a code
  /// issued for one amount and address does not open another.
  @POST('/wallet/withdrawal-code')
  Future<WalletWithdrawalCodeModel> requestWithdrawalCode(
    @Body() WalletWithdrawRequestModel body, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/wallet/withdraw')
  Future<WalletWithdrawalModel> withdraw({
    @Body() required WalletWithdrawRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Cancels a request that has not been sent yet. A 409 means it is past that.
  @POST('/wallet/withdrawals/{id}/cancel')
  Future<WalletWithdrawalModel> cancelWithdrawal(
    @Path('id') int id, {
    @CancelRequest() CancelToken? cancelToken,
  });

  @GET('/wallet/auto-withdrawal')
  Future<WalletAutoWithdrawalModel> getAutoWithdrawal({
    @CancelRequest() CancelToken? cancelToken,
  });

  @PUT('/wallet/auto-withdrawal')
  Future<WalletAutoWithdrawalModel> saveAutoWithdrawal({
    @Body() required WalletAutoWithdrawalRequestModel request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
