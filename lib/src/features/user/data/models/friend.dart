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
    String? title,

    /// `EVERYONE`/`FRIENDS`/`NOBODY`. Absent from a server that predates it,
    /// which `challengePolicyFromWire` reads as EVERYONE — the same answer the
    /// backend gives a user with no settings row.
    String? challengePolicy,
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

/// Wire relation value — mirrors the backend `FriendRelation`.
enum FriendStatusModelRelation {
  NONE,
  OUTGOING_PENDING,
  INCOMING_PENDING,
  FRIENDS,
}

/// Wire model for the viewer's relationship to a user — mirrors `FriendStatusDto`.
@Freezed(copyWith: false, equal: false)
abstract class FriendStatusModel with _$FriendStatusModel {
  const factory FriendStatusModel({
    required FriendStatusModelRelation relation,
  }) = _FriendStatusModel;

  factory FriendStatusModel.fromJson(Map<String, dynamic> json) =>
      _$FriendStatusModelFromJson(json);
}
