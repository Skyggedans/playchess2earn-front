import 'package:freezed_annotation/freezed_annotation.dart';

part 'change_password_model.freezed.dart';
part 'change_password_model.g.dart';

Map<String, dynamic> serializeChangePasswordModel(ChangePasswordModel value) =>
    value.toJson();

@Freezed(
  copyWith: false,
  equal: false,
)
class ChangePasswordModel with _$ChangePasswordModel {
  const factory ChangePasswordModel({
    required String password,
  }) = _ChangePasswordModel;

  factory ChangePasswordModel.fromJson(Map<String, dynamic> json) =>
      _$ChangePasswordModelFromJson(json);
}
