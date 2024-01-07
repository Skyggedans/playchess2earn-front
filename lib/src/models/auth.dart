import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth.freezed.dart';
part 'auth.g.dart';

Map<String, dynamic> serializeRefreshTokenRequest(RefreshTokenRequest value) =>
    value.toJson();

Map<String, dynamic> serializeSignInRequest(SignInRequest value) =>
    value.toJson();

RefreshTokenResponse deserializeRefreshTokenResponse(
        Map<String, dynamic> json) =>
    RefreshTokenResponse.fromJson(json);

SignInResponse deserializeSignInResponse(Map<String, dynamic> json) =>
    SignInResponse.fromJson(json);

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class SignInRequest with _$SignInRequest {
  const factory SignInRequest({
    required String username,
    required String password,
  }) = _SignInRequest;
}

@Freezed(
  copyWith: false,
  equal: false,
  toJson: false,
)
class SignInResponse with _$SignInResponse {
  const factory SignInResponse({
    required String accessToken,
    String? refreshToken,
  }) = _SignInResponse;

  factory SignInResponse.fromJson(Map<String, dynamic> json) =>
      _$SignInResponseFromJson(json);
}

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class RefreshTokenRequest with _$RefreshTokenRequest {
  const factory RefreshTokenRequest({
    required String accessToken,
    required String refreshToken,
  }) = _RefreshTokenRequest;
}

@Freezed(
  copyWith: false,
  equal: false,
  toJson: false,
)
class RefreshTokenResponse with _$RefreshTokenResponse {
  const factory RefreshTokenResponse({
    required String accessToken,
    required String refreshToken,
  }) = _RefreshTokenResponse;

  factory RefreshTokenResponse.fromJson(Map<String, dynamic> json) =>
      _$RefreshTokenResponseFromJson(json);
}
