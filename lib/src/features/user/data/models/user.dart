// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

export 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'user.freezed.dart';
part 'user.g.dart';

Map<String, dynamic> serializeCreateUserRequest(CreateUserRequest value) =>
    value.toJson();

Map<String, dynamic> serializeUpdateUserRequest(UpdateUserRequest value) =>
    value.toJson();

Map<String, dynamic> serializeChangePasswordRequest(
  ChangePasswordRequest value,
) => value.toJson();

Map<String, dynamic> serializeUserAvatar(UserAvatar value) => value.toJson();

UserModel deserializeUserModel(Map<String, dynamic> json) =>
    UserModel.fromJson(json);

StompUserModel deserializeStompUserModel(Map<String, dynamic> json) =>
    StompUserModel.fromJson(json);

UserAvatar deserializeUserAvatar(Map<String, dynamic> json) =>
    UserAvatar.fromJson(json);

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class UpdateUserRequest with _$UpdateUserRequest {
  // Nullable fields clear the stored value: the backend copies them onto the
  // user as-is (only nickname is required there).
  const factory UpdateUserRequest({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
  }) = _UpdateUserRequest;
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class ChangePasswordRequest with _$ChangePasswordRequest {
  const factory ChangePasswordRequest({required String password}) =
      _ChangePasswordRequest;
}

@Freezed(copyWith: false, equal: false)
abstract class UserAvatar with _$UserAvatar {
  const factory UserAvatar({required String avatarUrl}) = _UserAvatar;

  factory UserAvatar.fromJson(Map<String, dynamic> json) =>
      _$UserAvatarFromJson(json);
}

@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class CreateUserRequest with _$CreateUserRequest {
  const factory CreateUserRequest({
    required String email,
    required String nickname,
    required String password,
  }) = _CreateUserRequest;
}
