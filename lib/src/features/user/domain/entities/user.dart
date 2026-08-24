import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/chat_mute.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

part 'user.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class User with _$User {
  const factory User({
    required int id,
    String? email,
    required String nickname,
    // required List<Role> roles,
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
  }) = _User;
}
