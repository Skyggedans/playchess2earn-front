// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/user.auto_mappr.dart';

part 'user.freezed.dart';
part 'user.g.dart';

Map<String, dynamic> serializeCreateUserRequest(CreateUserRequest value) =>
    value.toJson();

Map<String, dynamic> serializeUpdateUserRequest(UpdateUserRequest value) =>
    value.toJson();

Map<String, dynamic> serializeChangePasswordRequest(
        ChangePasswordRequest value) =>
    value.toJson();

Map<String, dynamic> serializeUserAvatar(UserAvatar value) => value.toJson();

UserModel deserializeUserModel(Map<String, dynamic> json) =>
    UserModel.fromJson(json);

StompUserModel deserializeStompUserModel(Map<String, dynamic> json) =>
    StompUserModel.fromJson(json);

UserAvatar deserializeUserAvatar(Map<String, dynamic> json) =>
    UserAvatar.fromJson(json);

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
    int? rating,
  }) = _UserModel;

  const UserModel._();

  factory UserModel.fromEntity(User entity) => UserMapper().convert(entity);

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  User toEntity() => UserMapper().convert(this);
}

@Freezed(
  copyWith: false,
  equal: false,
)
class StompUserModel with _$StompUserModel {
  const factory StompUserModel({
    required int id,
    @JsonKey(name: 'e') required String email,
    @JsonKey(name: 'n') required String nickname,
    @JsonKey(name: 'r') List<Role>? roles,
    @JsonKey(name: 'c') String? country,
    @JsonKey(name: 'b') String? bio,
    @JsonKey(name: 'f') String? firstName,
    @JsonKey(name: 'l') String? lastName,
    @JsonKey(name: 'fi') String? fide,
    @JsonKey(name: 'us') String? uscf,
    @JsonKey(name: 'ec') String? ecf,
    @JsonKey(name: 'en') bool? enabled,
    @JsonKey(name: 'a') String? avatarUrl,
    @JsonKey(name: 'ra') int? rating,
  }) = _StompUserModel;

  const StompUserModel._();

  factory StompUserModel.fromEntity(User entity) =>
      UserMapper().convert(entity);

  factory StompUserModel.fromJson(Map<String, dynamic> json) =>
      _$StompUserModelFromJson(json);

  User toEntity() => UserMapper().convert(this);
}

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

@Freezed(
  copyWith: false,
  equal: false,
)
class UserAvatar with _$UserAvatar {
  const factory UserAvatar({
    required String avatarUrl,
  }) = _UserAvatar;

  factory UserAvatar.fromJson(Map<String, dynamic> json) =>
      _$UserAvatarFromJson(json);
}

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

@AutoMappr([
  MapType<UserModel, User>(),
  MapType<StompUserModel, User>(),
])
class UserMapper extends $UserMapper {}
