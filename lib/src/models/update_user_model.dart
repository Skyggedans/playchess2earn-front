import 'package:freezed_annotation/freezed_annotation.dart';

part 'update_user_model.freezed.dart';
part 'update_user_model.g.dart';

Map<String, dynamic> serializeUpdateUserModel(UpdateUserModel value) =>
    value.toJson();

@Freezed(
  copyWith: false,
  equal: false,
)
class UpdateUserModel with _$UpdateUserModel {
  const factory UpdateUserModel({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  }) = _UserUpdateApi;

  factory UpdateUserModel.fromJson(Map<String, dynamic> json) =>
      _$UpdateUserModelFromJson(json);
}
