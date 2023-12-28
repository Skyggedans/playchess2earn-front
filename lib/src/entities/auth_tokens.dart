import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_tokens.freezed.dart';

@Freezed(
  toJson: false,
  fromJson: false,
)
class AuthTokens with _$AuthTokens {
  const factory AuthTokens({
    required String accessToken,
    @Default(null) String? refreshToken,
  }) = _AuthTokens;
}
