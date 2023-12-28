import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_user_request.freezed.dart';
part 'update_user_request.g.dart';

Map<String, dynamic> serializeUpdateUserRequest(UpdateUserRequest value) =>
    value.toJson();

@Freezed(
  copyWith: false,
  equal: false,
)
class UpdateUserRequest with _$UpdateUserRequest {
  const factory UpdateUserRequest({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  }) = _UpdateUserRequest;

  factory UpdateUserRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateUserRequestFromJson(json);
}
