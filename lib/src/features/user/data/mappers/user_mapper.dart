import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/chat_mute.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

import 'user_mapper.auto_mappr.dart';

@AutoMappr(
  [
    MapType<UserModel, User>(),
    // StompUserModel carries no lock — the entity's field stays null, which is
    // correct: a lock only ever arrives on the /user/@me payload.
    MapType<StompUserModel, User>(),
    MapType<AccountLockModel, AccountLock>(
      fields: [
        Field('lockedAt', custom: UserMapper.lockedAt),
        Field('lockedUntil', custom: UserMapper.lockedUntil),
      ],
    ),
    MapType<ChatMuteModel, ChatMute>(
      fields: [
        Field('mutedAt', custom: UserMapper.mutedAt),
        Field('until', custom: UserMapper.mutedUntil),
      ],
    ),
  ],
  converters: [TypeConverter<String?, ChallengePolicy>(decodeChallengePolicy)],
)
class UserMapper extends $UserMapper {
  static DateTime lockedAt(AccountLockModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.lockedAt);

  /// Null survives as null — a permanent lock, liftable only by an appeal.
  static DateTime? lockedUntil(AccountLockModel model) {
    final until = model.lockedUntil;

    if (until == null) return null;

    return DateTime.fromMillisecondsSinceEpoch(until);
  }

  static DateTime mutedAt(ChatMuteModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.mutedAt);

  /// Null survives as null — a permanent mute, liftable only by an appeal.
  static DateTime? mutedUntil(ChatMuteModel model) {
    final until = model.mutedUntil;

    if (until == null) return null;

    return DateTime.fromMillisecondsSinceEpoch(until);
  }
}

ChallengePolicy decodeChallengePolicy(String? wire) =>
    challengePolicyFromWire(wire);

User userModelToUser(UserModel source) =>
    UserMapper().convert<UserModel, User>(source);

User stompUserModelToUser(StompUserModel source) =>
    UserMapper().convert<StompUserModel, User>(source);
