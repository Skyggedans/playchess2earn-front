import 'package:freezed_annotation/freezed_annotation.dart';

part 'referral.freezed.dart';

/// How far an attributed invitee has come. There is no `invited` arm: a link
/// visit is anonymous, so an invite that never became an account has no one to
/// name — the funnel's "invited" stage is a count, not a list.
enum ReferralStatus { joined, active }

/// Whether a reward has cleared the fair-play window. There is no `withdraw`
/// arm — withdrawal needs a wallet, and there isn't one yet.
enum ReferralAccrualState { paid, clearing }

/// How a referrer appears on the monthly leaderboard.
enum ReferralLeaderboardPrivacy { opted, anon, hidden }

/// The invite, the funnel and the reward split — everything the Referrals tab
/// needs above the fold. [link] is built by the backend so every client shares
/// one notion of the public origin.
@Freezed(fromJson: false, toJson: false)
abstract class ReferralSummary with _$ReferralSummary {
  const factory ReferralSummary({
    required String code,
    required String link,
    required double referrerReward,
    required double friendBonus,
    required int invitedCount,
    required int joinedCount,
    required int activeCount,
    required double available,
    required double clearing,
    required double earnedTotal,
    required ReferralLeaderboardPrivacy leaderboardPrivacy,
  }) = _ReferralSummary;
}

/// One person you invited. [reward] is null until they turn [ReferralStatus.active].
@Freezed(fromJson: false, toJson: false)
abstract class ReferralInvite with _$ReferralInvite {
  const factory ReferralInvite({
    required String nickname,
    required DateTime joinedAt,
    required ReferralStatus status,
    double? reward,
  }) = _ReferralInvite;
}

@Freezed(fromJson: false, toJson: false)
abstract class ReferralHistoryEntry with _$ReferralHistoryEntry {
  const factory ReferralHistoryEntry({
    required String nickname,
    required double amount,
    required ReferralAccrualState state,
    required DateTime at,
  }) = _ReferralHistoryEntry;
}

/// [nickname] and [region] are null on anonymised rows that are not your own.
@Freezed(fromJson: false, toJson: false)
abstract class ReferralLeaderboardEntry with _$ReferralLeaderboardEntry {
  const factory ReferralLeaderboardEntry({
    required int rank,
    String? nickname,
    String? region,
    required int activeCount,
    required double earned,
    required bool isMe,
  }) = _ReferralLeaderboardEntry;
}

/// [me] carries your own row when you rank below the cut; null when you are
/// hidden, unranked, or already in [entries].
@Freezed(fromJson: false, toJson: false)
abstract class ReferralLeaderboard with _$ReferralLeaderboard {
  const factory ReferralLeaderboard({
    required List<ReferralLeaderboardEntry> entries,
    required ReferralLeaderboardPrivacy privacy,
    ReferralLeaderboardEntry? me,
  }) = _ReferralLeaderboard;
}

/// The public face of a code, for the `/join/{code}` landing.
@Freezed(fromJson: false, toJson: false)
abstract class ReferralPreview with _$ReferralPreview {
  const factory ReferralPreview({
    required String code,
    required String referrerNickname,
    required double friendBonus,
  }) = _ReferralPreview;
}
