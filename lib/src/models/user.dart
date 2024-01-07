// ignore_for_file: constant_identifier_names

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';

part 'user.freezed.dart';
part 'user.g.dart';

UserResponse deserializeUserResponse(Map<String, dynamic> json) =>
    UserResponse.fromJson(json);

enum Role {
  ANONYMOUS,
  USER,
}

@Freezed(
  copyWith: false,
  equal: false,
)
class UserResponse with _$UserResponse {
  const UserResponse._();

  const factory UserResponse({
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
  }) = _UserResponse;

  factory UserResponse.fromJson(Map<String, dynamic> json) =>
      _$UserResponseFromJson(json);

  User toEntity() => User(
        id: id,
        email: email,
        nickname: nickname,
        bio: bio,
        avatarUrl: avatarUrl,
        country: country,
        firstName: firstName,
        lastName: lastName,
      );
}
