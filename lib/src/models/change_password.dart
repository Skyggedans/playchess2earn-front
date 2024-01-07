import 'package:freezed_annotation/freezed_annotation.dart';

part 'change_password.freezed.dart';
part 'change_password.g.dart';

Map<String, dynamic> serializeChangePasswordRequest(
        ChangePasswordRequest value) =>
    value.toJson();

@Freezed(
  copyWith: false,
  equal: false,
  fromJson: false,
  toJson: true,
)
class ChangePasswordRequest with _$ChangePasswordRequest {
  const factory ChangePasswordRequest({
    required String password,
  }) = _ChangePasswordRequest;
}
