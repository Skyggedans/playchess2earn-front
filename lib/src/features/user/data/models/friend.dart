// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'friend.freezed.dart';
part 'friend.g.dart';

/// Wire model for one accepted friend — mirrors the backend `FriendDto`.
@Freezed(copyWith: false, equal: false)
abstract class FriendModel with _$FriendModel {
  const factory FriendModel({
    required int id,
    required String nickname,
    required int rating,
    String? avatarUrl,
    required String presence,
    required bool mutual,
  }) = _FriendModel;

  factory FriendModel.fromJson(Map<String, dynamic> json) =>
      _$FriendModelFromJson(json);
}

/// Wire model for one incoming friend request — mirrors `FriendRequestDto`.
@Freezed(copyWith: false, equal: false)
abstract class FriendRequestModel with _$FriendRequestModel {
  const factory FriendRequestModel({
    required int userId,
    required String nickname,
    required int rating,
    String? avatarUrl,
    required int createdAt,
  }) = _FriendRequestModel;

  factory FriendRequestModel.fromJson(Map<String, dynamic> json) =>
      _$FriendRequestModelFromJson(json);
}
