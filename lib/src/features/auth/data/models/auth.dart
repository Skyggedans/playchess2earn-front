import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth.freezed.dart';
part 'auth.g.dart';

Map<String, dynamic> serializeRefreshTokenRequest(RefreshTokenRequest value) =>
    value.toJson();

Map<String, dynamic> serializeSignInRequest(SignInRequest value) =>
    value.toJson();

Map<String, dynamic> serializeSignOutRequest(SignOutRequest value) =>
    value.toJson();

Map<String, dynamic> serializeWalletNonceRequest(WalletNonceRequest value) =>
    value.toJson();

Map<String, dynamic> serializeWalletVerifyRequest(WalletVerifyRequest value) =>
    value.toJson();

WalletNonceResponse deserializeWalletNonceResponse(Map<String, dynamic> json) =>
    WalletNonceResponse.fromJson(json);

RefreshTokenResponse deserializeRefreshTokenResponse(
  Map<String, dynamic> json,
) => RefreshTokenResponse.fromJson(json);

SignInResponse deserializeSignInResponse(Map<String, dynamic> json) =>
    SignInResponse.fromJson(json);

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class SignInRequest with _$SignInRequest {
  const factory SignInRequest({
    required String username,
    required String password,
  }) = _SignInRequest;
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class SignInResponse with _$SignInResponse {
  const factory SignInResponse({
    required String accessToken,
    String? refreshToken,
  }) = _SignInResponse;

  factory SignInResponse.fromJson(Map<String, dynamic> json) =>
      _$SignInResponseFromJson(json);
}

/// What a sign-out presents (EG-538): the device's tokens, either or both. The
/// server ends the session each one that is still good belongs to.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class SignOutRequest with _$SignOutRequest {
  const factory SignOutRequest({String? accessToken, String? refreshToken}) =
      _SignOutRequest;
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class RefreshTokenRequest with _$RefreshTokenRequest {
  const factory RefreshTokenRequest({
    required String accessToken,
    required String refreshToken,
  }) = _RefreshTokenRequest;
}

@Freezed(copyWith: false, equal: false, toJson: false)
abstract class RefreshTokenResponse with _$RefreshTokenResponse {
  const factory RefreshTokenResponse({
    required String accessToken,
    required String refreshToken,
  }) = _RefreshTokenResponse;

  factory RefreshTokenResponse.fromJson(Map<String, dynamic> json) =>
      _$RefreshTokenResponseFromJson(json);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class WalletNonceRequest with _$WalletNonceRequest {
  const factory WalletNonceRequest({required String address}) =
      _WalletNonceRequest;
}

/// The server's sign-in challenge.
///
/// [message] is the finished EIP-4361 text. The client signs it verbatim and
/// never composes its own — verification compares against the exact bytes the
/// server stored.
@Freezed(copyWith: false, equal: false, toJson: false)
abstract class WalletNonceResponse with _$WalletNonceResponse {
  const factory WalletNonceResponse({
    required String nonce,
    required String message,
    required int expiresAt,
  }) = _WalletNonceResponse;

  factory WalletNonceResponse.fromJson(Map<String, dynamic> json) =>
      _$WalletNonceResponseFromJson(json);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class WalletVerifyRequest with _$WalletVerifyRequest {
  const factory WalletVerifyRequest({
    required String nonce,
    required String signature,
  }) = _WalletVerifyRequest;
}

/// What the Telegram Mini App posts to sign in (EG-849): the launch's signed
/// `initData`, verbatim — the server checks the bot token's signature over it.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class TelegramSignInRequest with _$TelegramSignInRequest {
  const factory TelegramSignInRequest({required String initData}) =
      _TelegramSignInRequest;
}
