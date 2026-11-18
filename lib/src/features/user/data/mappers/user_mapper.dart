import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:collection/collection.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/chat_mute.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_presence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_sponsor.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_winner_badge.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/enums/account_lock_kind.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

import 'user_mapper.auto_mappr.dart';

@AutoMappr(
  [
    MapType<UserModel, User>(
      fields: [Field('isAdmin', custom: UserMapper.isAdmin)],
    ),
    // StompUserModel carries no lock — the entity's field stays null, which is
    // correct: a lock only ever arrives on the /user/@me payload. Presence is
    // rebuilt from the flat `ls` the realtime shape sends instead of the nested
    // object, so a lobby row updated over the socket keeps the last-seen the
    // REST page was already showing.
    MapType<StompUserModel, User>(
      fields: [
        Field('presence', custom: UserMapper.stompPresence),
        Field('isAdmin', custom: UserMapper.stompIsAdmin),
      ],
    ),
    MapType<AccountLockModel, AccountLock>(
      fields: [
        Field('lockedAt', custom: UserMapper.lockedAt),
        Field('lockedUntil', custom: UserMapper.lockedUntil),
      ],
    ),
    MapType<UserPresenceModel, UserPresence>(
      fields: [
        Field('isOnline', from: 'online'),
        Field('lastSeenAt', custom: UserMapper.lastSeenAt),
      ],
    ),
    MapType<UserSponsorModel, UserSponsor>(
      fields: [Field('isVerified', from: 'verified')],
    ),
    MapType<UserWinnerBadgeModel, UserWinnerBadge>(
      fields: [Field('wonAt', custom: UserMapper.wonAt)],
    ),
    MapType<ChatMuteModel, ChatMute>(
      fields: [
        Field('mutedAt', custom: UserMapper.mutedAt),
        Field('until', custom: UserMapper.mutedUntil),
      ],
    ),
  ],
  converters: [
    TypeConverter<String?, ChallengePolicy>(decodeChallengePolicy),
    TypeConverter<String?, ReputationBand?>(decodeReputationBand),
    TypeConverter<String?, AccountLockKind?>(decodeAccountLockKind),
  ],
)
class UserMapper extends $UserMapper {
  /// Absent roles are "not an administrator": only the signed-in user's own
  /// payload is guaranteed to carry them.
  static bool isAdmin(UserModel model) =>
      model.roles?.contains(Role.ADMIN) ?? false;

  static bool stompIsAdmin(StompUserModel model) =>
      model.roles?.contains(Role.ADMIN) ?? false;

  static DateTime wonAt(UserWinnerBadgeModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.wonAt);

  static DateTime lockedAt(AccountLockModel model) =>
      DateTime.fromMillisecondsSinceEpoch(model.lockedAt);

  /// Null survives as null — a permanent lock, liftable only by an appeal.
  static DateTime? lockedUntil(AccountLockModel model) {
    final until = model.lockedUntil;

    if (until == null) return null;

    return DateTime.fromMillisecondsSinceEpoch(until);
  }

  /// Absent while the account is online — the server withholds it there,
  /// because the stamp would be the start of their current session.
  static DateTime? lastSeenAt(UserPresenceModel model) {
    final at = model.lastSeenAt;

    if (at == null) return null;

    return DateTime.fromMillisecondsSinceEpoch(at);
  }

  /// Presence from the flat realtime fields.
  ///
  /// The frame carries no `online` of its own — the row's `creatorOnline` says
  /// that — so a stamp means "away since", and its absence means the server had
  /// nothing to say rather than "online".
  static UserPresence? stompPresence(StompUserModel model) {
    final at = model.lastSeenAt;

    if (at == null) return null;

    return UserPresence(
      isOnline: false,
      lastSeenAt: DateTime.fromMillisecondsSinceEpoch(at),
    );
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

/// A band this build has no name for stays null rather than guessing a
/// neighbour: an unknown rung is drawn as no chip, never as the wrong colour.
ReputationBand? decodeReputationBand(String? wire) =>
    ReputationBand.values.firstWhereOrNull((b) => b.name.toUpperCase() == wire);

User userModelToUser(UserModel source) =>
    UserMapper().convert<UserModel, User>(source);

User stompUserModelToUser(StompUserModel source) =>
    UserMapper().convert<StompUserModel, User>(source);
