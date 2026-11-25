import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/auth/data/models/auth.dart';
import 'package:retrofit/retrofit.dart';

part 'auth_api.g.dart';

@RestApi(parser: .FlutterCompute)
abstract class AuthApi {
  factory AuthApi(Dio dio, {String baseUrl}) = _AuthApi;

  @POST('/auth/login')
  Future<SignInResponse> signIn({
    @Body() required SignInRequest request,
    @Header('X-Device-Name') String? deviceName,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/auth/wallet/nonce')
  Future<WalletNonceResponse> walletNonce({
    @Body() required WalletNonceRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Returns the same token pair as `/auth/login` — the shape is identical, so
  /// the response model is reused rather than duplicated.
  @POST('/auth/wallet/verify')
  Future<SignInResponse> walletVerify({
    @Body() required WalletVerifyRequest request,
    @Header('X-Device-Name') String? deviceName,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Redeems the Telegram Mini App's signed launch data (EG-849) for the same
  /// token pair as `/auth/login`.
  @POST('/auth/telegram')
  Future<SignInResponse> telegramSignIn({
    @Body() required TelegramSignInRequest request,
    @Header('X-Device-Name') String? deviceName,
    @CancelRequest() CancelToken? cancelToken,
  });

  @POST('/auth/token')
  Future<RefreshTokenResponse> refreshToken({
    @Body() required RefreshTokenRequest request,
    @Header('X-Device-Name') String? deviceName,
    @CancelRequest() CancelToken? cancelToken,
  });

  /// Ends the session the tokens belong to (EG-538). Answers 204 whatever it
  /// is sent, never a 401.
  @POST('/auth/logout')
  Future<void> signOut({
    @Body() required SignOutRequest request,
    @CancelRequest() CancelToken? cancelToken,
  });
}
