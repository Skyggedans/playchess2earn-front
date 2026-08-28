import 'package:freezed_annotation/freezed_annotation.dart';

part 'follow.freezed.dart';
part 'follow.g.dart';

/// Wire model for the viewer's follow state — mirrors the backend `FollowStatusDto`.
@Freezed(copyWith: false, equal: false)
abstract class FollowStatusModel with _$FollowStatusModel {
  const factory FollowStatusModel({required bool following}) =
      _FollowStatusModel;

  factory FollowStatusModel.fromJson(Map<String, dynamic> json) =>
      _$FollowStatusModelFromJson(json);
}

/// Wire model for a user's follower / following counts — mirrors `FollowCountsDto`.
@Freezed(copyWith: false, equal: false)
abstract class FollowCountsModel with _$FollowCountsModel {
  const factory FollowCountsModel({
    required int followers,
    required int following,
  }) = _FollowCountsModel;

  factory FollowCountsModel.fromJson(Map<String, dynamic> json) =>
      _$FollowCountsModelFromJson(json);
}

/// One person the viewer follows.
@Freezed(copyWith: false, equal: false)
abstract class FollowedUserModel with _$FollowedUserModel {
  const factory FollowedUserModel({
    required int userId,
    required String nickname,
    String? avatarUrl,
  }) = _FollowedUserModel;

  factory FollowedUserModel.fromJson(Map<String, dynamic> json) =>
      _$FollowedUserModelFromJson(json);
}
