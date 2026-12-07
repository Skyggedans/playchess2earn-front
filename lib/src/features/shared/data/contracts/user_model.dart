// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

/// Mirrors the backend's `UserRole`. SERVICE marks an account the platform
/// runs for itself (the deploy canary's players), always alongside USER; BOT a
/// computer opponent (EG-882). UNKNOWN stands in for a role the server added
/// after this build: the live-games topic decodes every board in one list, so
/// a role the client could not read used to blank the whole list.
enum Role { ANONYMOUS, USER, MODERATOR, ADMIN, SERVICE, BOT, UNKNOWN }

/// The signed-in user's standing account lock — mirrors the backend
/// `AccountLockDto`. Present only on `GET /user/@me`; the backend never sends it
/// for another player's profile, so a visitor's client cannot render a lockout
/// even in error. Timestamps are epoch ms; `lockedUntil` null means permanent.
/// `kind` is `FREEZE` or `BAN` (EG-782), absent from a server that predates it.
@Freezed(copyWith: false, equal: false)
abstract class AccountLockModel with _$AccountLockModel {
  const factory AccountLockModel({
    required String reason,
    required int lockedAt,
    int? lockedUntil,
    int? caseId,
    String? kind,
  }) = _AccountLockModel;

  factory AccountLockModel.fromJson(Map<String, dynamic> json) =>
      _$AccountLockModelFromJson(json);
}

/// The signed-in user's standing chat mute — mirrors the backend
/// `ChatMuteDto`, on exactly the same terms as [AccountLockModel]: present only
/// on `GET /user/@me`, so nobody else's client learns that a player has been
/// muted. Timestamps are epoch ms; `mutedUntil` null means permanent.
@Freezed(copyWith: false, equal: false)
abstract class ChatMuteModel with _$ChatMuteModel {
  const factory ChatMuteModel({
    required String reason,
    required int mutedAt,
    int? mutedUntil,
    int? caseId,
  }) = _ChatMuteModel;

  factory ChatMuteModel.fromJson(Map<String, dynamic> json) =>
      _$ChatMuteModelFromJson(json);
}

/// Whether an account is at the board, and when it last was — mirrors the
/// backend `UserPresenceDto`.
///
/// The whole object is absent from a profile whose `onlineVisibility` does not
/// admit this viewer, which is NOT the same as `online: false`. Absent means
/// "not yours to see" and is drawn as nothing at all; false means away, and
/// carries [lastSeenAt].
///
/// [lastSeenAt] is epoch ms, null for an account that has never connected, and
/// deliberately absent while [online] is true — for a connected account the
/// stamp is when their newest session opened, not now.
@Freezed(copyWith: false, equal: false)
abstract class UserPresenceModel with _$UserPresenceModel {
  const factory UserPresenceModel({required bool online, int? lastSeenAt}) =
      _UserPresenceModel;

  factory UserPresenceModel.fromJson(Map<String, dynamic> json) =>
      _$UserPresenceModelFromJson(json);
}

/// The brand a player acts for — mirrors the backend `UserSponsorDto` (EG-756).
///
/// Present on a public profile only, and only for a brand whose page is public
/// (verified or restricted); absent for everybody else and from the players
/// nested on a lobby row. [logoUrl] and [accent] are absent when the brand set
/// none.
@Freezed(copyWith: false, equal: false)
abstract class UserSponsorModel with _$UserSponsorModel {
  const factory UserSponsorModel({
    required int id,
    required String slug,
    required String name,
    String? logoUrl,
    String? accent,
    required bool verified,
  }) = _UserSponsorModel;

  factory UserSponsorModel.fromJson(Map<String, dynamic> json) =>
      _$UserSponsorModelFromJson(json);
}

/// One winner badge a player carries — mirrors the backend
/// `UserWinnerBadgeDto` (EG-763).
///
/// A paid place on an event of a brand's campaigns, for a brand the player let
/// put them on a badge. Present on a public profile only. [wonAt] is when the
/// event ended, in epoch milliseconds; [logoUrl] and [accent] are absent when
/// the brand set none.
@Freezed(copyWith: false, equal: false)
abstract class UserWinnerBadgeModel with _$UserWinnerBadgeModel {
  const factory UserWinnerBadgeModel({
    required int sponsorId,
    required String sponsorSlug,
    required String sponsorName,
    String? logoUrl,
    String? accent,
    required int place,
    required int wonAt,
  }) = _UserWinnerBadgeModel;

  factory UserWinnerBadgeModel.fromJson(Map<String, dynamic> json) =>
      _$UserWinnerBadgeModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class UserModel with _$UserModel {
  const factory UserModel({
    required int id,

    /// Only ever your own: the backend fills it in on the `/user/@me` paths and
    /// leaves it out everywhere else, because this same model is a public
    /// profile and both players nested on a lobby row.
    String? email,
    required String nickname,
    @JsonKey(unknownEnumValue: Role.UNKNOWN) List<Role>? roles,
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
    String? lichess,
    String? chessdotcom,
    bool? enabled,
    String? avatarUrl,
    int? rating,

    /// Tier badge derived from [rating] server-side (GM/IM/FM/CM), absent below
    /// CM. Sent only on the full `UserDto`, never on the STOMP contract.
    String? title,

    /// The Kickstarter backer badge's label and icon key (EG-877).
    String? backerBadgeLabel,
    String? backerBadgeIcon,
    int? reputation,
    int? createdAt,
    int? onboardingCompletedAt,
    int? timePlayedMs,
    int? gamesCompleted,
    int? gamesStarted,
    String? challengePolicy,
    AccountLockModel? lock,
    ChatMuteModel? mute,

    /// The band [reputation] falls into, derived server-side from the same enum
    /// every other consumer gates on. Absent on the STOMP contract, which
    /// carries the bare score.
    String? reputationBand,

    /// Null when this viewer may not see it — see [UserPresenceModel].
    UserPresenceModel? presence,

    /// Null when the player acts for no public brand — see [UserSponsorModel].
    UserSponsorModel? sponsor,

    /// Null when the player carries none — see [UserWinnerBadgeModel].
    List<UserWinnerBadgeModel>? winnerBadges,

    /// Whether the account is the computer (EG-883). Absent from a server
    /// that predates bots, which had none.
    @Default(false) bool isBot,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class StompUserModel with _$StompUserModel {
  const factory StompUserModel({
    required int id,

    /// Absent from every realtime frame: the backend broadcasts these on the
    /// public, anonymously-subscribable topics, so it stopped populating the
    /// address. Nullable rather than removed so an old frame still decodes.
    @JsonKey(name: 'e') String? email,
    @JsonKey(name: 'n') required String nickname,
    @JsonKey(name: 'r', unknownEnumValue: Role.UNKNOWN) List<Role>? roles,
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
    @JsonKey(name: 'li') String? lichess,
    @JsonKey(name: 'cd') String? chessdotcom,
    @JsonKey(name: 'en') bool? enabled,
    @JsonKey(name: 'a') String? avatarUrl,
    @JsonKey(name: 'ra') int? rating,
    @JsonKey(name: 'rp') int? reputation,
    @JsonKey(name: 'ca') int? createdAt,

    /// The badge beside the rating, mirroring [UserModel.title]. Public for the
    /// same reason the rating is: it rests on the same proven account link.
    @JsonKey(name: 'ti') String? title,

    /// The Kickstarter backer badge (EG-877), mirroring [UserModel].
    @JsonKey(name: 'bb') String? backerBadgeLabel,
    @JsonKey(name: 'bi') String? backerBadgeIcon,

    /// When this account was last at the board, epoch ms — flattened rather
    /// than nested the way [UserModel.presence] is, because the realtime shape
    /// trades structure for bytes everywhere else too. Absent while they are
    /// connected, on purpose: see [UserPresenceModel].
    @JsonKey(name: 'ls') int? lastSeenAt,

    /// Whether the account is the computer (EG-883), mirroring
    /// [UserModel.isBot]; absent for a human.
    @JsonKey(name: 'bt') @Default(false) bool isBot,
  }) = _StompUserModel;

  factory StompUserModel.fromJson(Map<String, dynamic> json) =>
      _$StompUserModelFromJson(json);
}
