import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class User with _$User {
  const factory User({
    required int id,
    required String email,
    required String nickname,
    // required List<Role> roles,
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
    int? createdAt,
  }) = _User;
}
