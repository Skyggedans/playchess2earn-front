import 'package:freezed_annotation/freezed_annotation.dart';

part 'signin_response.freezed.dart';
part 'signin_response.g.dart';

SignInResponse deserializeSignInResponse(Map<String, dynamic> json) =>
    SignInResponse.fromJson(json);

@Freezed(
  copyWith: false,
  equal: false,
)
class SignInResponse with _$SignInResponse {
  const factory SignInResponse({
    required String accessToken,
    required String refreshToken,
  }) = _SignInResponse;

  factory SignInResponse.fromJson(Map<String, dynamic> json) =>
      _$SignInResponseFromJson(json);
}
