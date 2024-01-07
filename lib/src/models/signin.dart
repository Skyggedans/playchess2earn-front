import 'package:freezed_annotation/freezed_annotation.dart';

part 'signin.freezed.dart';
part 'signin.g.dart';

Map<String, dynamic> serializeSignInRequest(SignInRequest value) =>
    value.toJson();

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

SignInResponse deserializeSignInResponse(Map<String, dynamic> json) =>
    SignInResponse.fromJson(json);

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
