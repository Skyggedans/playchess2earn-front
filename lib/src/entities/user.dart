import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/models/models.dart';

part 'user.freezed.dart';

@Freezed(toJson: false, fromJson: false)
class User with _$User {
  const factory User({
    required int id,
    required String email,
    required String nickname,
    // required List<Role> roles,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
    required String fide,
    required String uscf,
    required String ecf,
    required bool enabled,
    required String avatarUrl,
  }) = _User;

  factory User.fromModel(UserModel userApi) => User(
        id: userApi.id,
        email: userApi.email,
        nickname: userApi.nickname,
        country: userApi.country,
        bio: userApi.bio,
        firstName: userApi.firstName,
        lastName: userApi.lastName,
        fide: userApi.fide,
        uscf: userApi.uscf,
        ecf: userApi.ecf,
        enabled: userApi.enabled,
        avatarUrl: userApi.avatarUrl,
      );
}
