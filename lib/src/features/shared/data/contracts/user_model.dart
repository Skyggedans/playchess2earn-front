// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

enum Role { ANONYMOUS, USER, MODERATOR, ADMIN }

@Freezed(copyWith: false, equal: false)
abstract class UserModel with _$UserModel {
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
    String? twitch,
    String? youtube,
    String? x,
    String? discord,
    bool? enabled,
    String? avatarUrl,
    int? rating,
    int? reputation,
    int? createdAt,
    int? timePlayedMs,
    int? gamesCompleted,
    int? gamesStarted,
    String? challengePolicy,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class StompUserModel with _$StompUserModel {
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
    @JsonKey(name: 'tw') String? twitch,
    @JsonKey(name: 'yt') String? youtube,
    @JsonKey(name: 'xh') String? x,
    @JsonKey(name: 'dc') String? discord,
    @JsonKey(name: 'en') bool? enabled,
    @JsonKey(name: 'a') String? avatarUrl,
    @JsonKey(name: 'ra') int? rating,
    @JsonKey(name: 'ca') int? createdAt,
  }) = _StompUserModel;

  factory StompUserModel.fromJson(Map<String, dynamic> json) =>
      _$StompUserModelFromJson(json);
}
