import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

part 'profile_activity.freezed.dart';

/// What kind of thing a profile activity row reports.
///
/// [unknown] is client-only, mirroring the data layer's `UNKNOWN` fallback: it
/// stands in for a kind the server grew after this build shipped, and such a
/// row is dropped rather than rendered as a blank.
enum ProfileActivityKind {
  gamesPlayed,
  tournamentPrize,
  referralBonus,
  missionReward,
  fairPlayRefund,
  deposit,
  reputation,
  unknown,
}

/// The W/D/L breakdown behind a [ProfileActivityKind.gamesPlayed] row.
@Freezed(fromJson: false, toJson: false)
abstract class ProfileActivityCounts with _$ProfileActivityCounts {
  const factory ProfileActivityCounts({
    required int games,
    required int wins,
    required int draws,
    required int losses,
    required GameSpeedClass speed,
  }) = _ProfileActivityCounts;
}

/// One row of the profile activity feed.
///
/// Every money field is nullable and stays null for a visitor who may not see
/// it — the server omits the key rather than sending a zero, and the two claims
/// are different: "not your business" is not "nothing happened".
@Freezed(fromJson: false, toJson: false)
abstract class ProfileActivity with _$ProfileActivity {
  const factory ProfileActivity({
    required String id,
    required ProfileActivityKind kind,
    required DateTime at,
    double? amountUsd,
    int? ratingDelta,
    int? reputationDelta,

    /// A tournament's name. Never a rendered sentence — the copy is the
    /// client's, keyed off [kind].
    String? subjectName,
    ProfileActivityCounts? counts,

    /// A tournament id or a game id, for the deep link.
    String? targetId,
  }) = _ProfileActivity;
}

/// Lifetime winnings for one profile header.
@Freezed(fromJson: false, toJson: false)
abstract class UserEarnings with _$UserEarnings {
  const factory UserEarnings({
    required int userId,
    required double totalUsd,
    required String currency,
  }) = _UserEarnings;
}
