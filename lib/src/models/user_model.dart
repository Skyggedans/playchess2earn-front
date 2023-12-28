// ignore_for_file: constant_identifier_names

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';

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
  const UserModel._();

  const factory UserModel({
    required int id,
    required String email,
    required String nickname,
    List<Role>? roles,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
    String? fide,
    String? uscf,
    String? ecf,
    bool? enabled,
    String? avatarUrl,
  }) = _UserApi;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);
}
