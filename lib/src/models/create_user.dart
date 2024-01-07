import 'package:freezed_annotation/freezed_annotation.dart';

part 'create_user.freezed.dart';
part 'create_user.g.dart';

Map<String, dynamic> serializeCreateUserRequest(CreateUserRequest value) =>
    value.toJson();

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class CreateUserRequest with _$CreateUserRequest {
  const factory CreateUserRequest({
    required String email,
    required String nickname,
    required String password,
  }) = _CreateUserRequest;
}
