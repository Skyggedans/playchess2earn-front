import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_user.freezed.dart';
part 'update_user.g.dart';

Map<String, dynamic> serializeUpdateUserRequest(UpdateUserRequest value) =>
    value.toJson();

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class UpdateUserRequest with _$UpdateUserRequest {
  const factory UpdateUserRequest({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  }) = _UpdateUserRequest;
}
