// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'friend.freezed.dart';
part 'friend.g.dart';

/// Wire presence value — mirrors the backend `FriendPresence`. ONLINE is not
/// produced by the backend yet (no global presence registry).
enum FriendModelPresence { ONLINE, PLAYING, OFFLINE }

/// Wire model for one accepted friend — mirrors the backend `FriendDto`.
@Freezed(copyWith: false, equal: false)
abstract class FriendModel with _$FriendModel {
  const factory FriendModel({
    required int id,
    required String nickname,
    required int rating,
    String? avatarUrl,
    required FriendModelPresence presence,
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
