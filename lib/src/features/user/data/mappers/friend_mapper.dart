import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/friend.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

import 'friend_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<FriendModel, Friend>(
    fields: [
      Field('isMutual', from: 'mutual'),
      Field('challengePolicy', custom: FriendMapper.challengePolicy),
    ],
  ),
  MapType<FriendRequestModel, FriendRequest>(
    fields: [Field('createdAt', custom: FriendMapper.createdAt)],
  ),
], converters: _friendConverters)
class FriendMapper extends $FriendMapper {
  static DateTime createdAt(FriendRequestModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.createdAt);

  static ChallengePolicy challengePolicy(FriendModel model) =>
      challengePolicyFromWire(model.challengePolicy);
}

const _friendConverters = [
  TypeConverter<FriendModelPresence, FriendPresence>(
    friendModelPresenceToFriendPresence,
  ),
];

FriendPresence friendModelPresenceToFriendPresence(
  FriendModelPresence source,
) => switch (source) {
  .ONLINE => .online,
  .PLAYING => .playing,
  .OFFLINE => .offline,
};

Friend friendModelToEntity(FriendModel source) =>
    FriendMapper().convert<FriendModel, Friend>(source);

FriendRequest friendRequestModelToEntity(FriendRequestModel source) =>
    FriendMapper().convert<FriendRequestModel, FriendRequest>(source);
