import 'package:freezed_annotation/freezed_annotation.dart';

part 'create_user_model.freezed.dart';
part 'create_user_model.g.dart';

Map<String, dynamic> serializeCreateUserModel(CreateUserModel value) =>
    value.toJson();

@Freezed(
  copyWith: false,
  equal: false,
)
class CreateUserModel with _$CreateUserModel {
  const factory CreateUserModel({
    required String email,
    required String nickname,
    required String password,
  }) = _CreateUserModel;

  factory CreateUserModel.fromJson(Map<String, dynamic> json) =>
      _$CreateUserModelFromJson(json);
}
