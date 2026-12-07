import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/chat_mute.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_presence.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_sponsor.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_winner_badge.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

part 'user.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class User with _$User {
  const factory User({
    required int id,
    String? email,
    required String nickname,

    /// Whether the account holds the ADMIN role — the only role the client acts
    /// on (the sponsor review page and its menu entry). The server enforces it
    /// on every admin call; this only decides what is drawn.
    @Default(false) bool isAdmin,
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

    /// Tier badge the server derived from [rating] — "GM"/"IM"/"FM"/"CM", or
    /// null below CM. Null, never "": an empty string would draw an empty chip.
    String? title,

    /// The Kickstarter backer badge (EG-877): its label and the icon key the
    /// client draws, or null.
    String? backerBadgeLabel,
    String? backerBadgeIcon,

    /// Whether the account is the computer (EG-883) — drawn with a BOT chip
    /// wherever its nickname is, so nobody mistakes it for a person.
    @Default(false) bool isBot,
    int? reputation,
    int? createdAt,

    /// Epoch-ms when the user finished/skipped onboarding; null gates the wizard.
    int? onboardingCompletedAt,
    int? timePlayedMs,
    int? gamesCompleted,
    int? gamesStarted,
    @Default(ChallengePolicy.everyone) ChallengePolicy challengePolicy,

    /// The lock in force on this account, when it is the signed-in user's own.
    /// Always null for another player's profile — the backend only sends it on
    /// `/user/@me`. Non-null is what puts the app into the lockout view.
    AccountLock? lock,

    /// The chat mute in force on this account, when it is the signed-in user's
    /// own. Always null for another player's profile. Non-null is what replaces
    /// every composer with an explanation instead of a dead field.
    ChatMute? mute,

    /// The band [reputation] falls into, as the server derived it.
    ///
    /// Read this rather than re-deriving it from the score: the server and the
    /// client each held a copy of the ladder, and the profile chip could
    /// disagree with the Reputation tab the day a threshold moved. Null on the
    /// realtime contract, which carries the bare score.
    ReputationBand? reputationBand,

    /// Whether this account is at the board — null when the viewer may not
    /// know, which is not the same as being away. See [UserPresence].
    UserPresence? presence,

    /// The brand this player acts for, when its page is public — what a
    /// visitor's sponsor card draws. Null for everybody else, on the realtime
    /// contract, and from a server that predates EG-756. See [UserSponsor].
    UserSponsor? sponsor,

    /// The winner badges this player carries, the latest first — what the
    /// profile header draws under the nickname. Null when there are none, on
    /// the realtime contract, and from a server that predates EG-763. See
    /// [UserWinnerBadge].
    List<UserWinnerBadge>? winnerBadges,
  }) = _User;
}
