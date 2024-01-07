import 'package:freezed_annotation/freezed_annotation.dart';

part 'refresh_token.freezed.dart';
part 'refresh_token.g.dart';

Map<String, dynamic> serializeRefreshTokenRequest(RefreshTokenRequest value) =>
    value.toJson();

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

RefreshTokenResponse deserializeRefreshTokenResponse(
        Map<String, dynamic> json) =>
    RefreshTokenResponse.fromJson(json);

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
