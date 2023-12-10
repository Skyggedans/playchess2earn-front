import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

UserModel deserializeUserModel(Map<String, dynamic> json) =>
    UserModel.fromJson(json);

enum Role {
  ANONYMOUS,
  USER,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class UserModel with _$UserModel {
  const factory UserModel({
    required int id,
    required String email,
    required String nickname,
    required List<Role> roles,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
    required String fide,
    required String uscf,
    required String ecf,
    required bool enabled,
    required String avatarUrl,
  }) = _UserApi;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);
}
