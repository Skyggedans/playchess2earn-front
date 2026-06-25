import 'package:playchess2earn/src/features/user/data/models/friend.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';

Friend friendModelToEntity(FriendModel model) {
  return Friend(
    id: model.id,
    nickname: model.nickname,
    rating: model.rating,
    avatarUrl: model.avatarUrl,
    presence: _presence(model.presence),
    isMutual: model.mutual,
  );
}

FriendRequest friendRequestModelToEntity(FriendRequestModel model) {
  return FriendRequest(
    userId: model.userId,
    nickname: model.nickname,
    rating: model.rating,
    avatarUrl: model.avatarUrl,
    createdAt: DateTime.fromMillisecondsSinceEpoch(model.createdAt),
  );
}

FriendPresence _presence(String raw) => switch (raw) {
  'PLAYING' => .playing,
  'ONLINE' => .online,
  _ => .offline,
};
