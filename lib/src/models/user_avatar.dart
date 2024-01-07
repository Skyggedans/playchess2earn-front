import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_avatar.freezed.dart';
part 'user_avatar.g.dart';

Map<String, dynamic> serializeUserAvatar(UserAvatar value) => value.toJson();

UserAvatar deserializeUserAvatar(Map<String, dynamic> json) =>
    UserAvatar.fromJson(json);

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
