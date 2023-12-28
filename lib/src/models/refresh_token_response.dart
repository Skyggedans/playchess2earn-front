import 'package:freezed_annotation/freezed_annotation.dart';

part 'refresh_token_response.freezed.dart';
part 'refresh_token_response.g.dart';

RefreshTokenResponse deserializeRefreshTokenResponse(
        Map<String, dynamic> json) =>
    RefreshTokenResponse.fromJson(json);

@Freezed(
  copyWith: false,
  equal: false,
)
class RefreshTokenResponse with _$RefreshTokenResponse {
  const factory RefreshTokenResponse({
    required String accessToken,
    required String refreshToken,
  }) = _RefreshTokenResponse;

  factory RefreshTokenResponse.fromJson(Map<String, dynamic> json) =>
      _$RefreshTokenResponseFromJson(json);
}
