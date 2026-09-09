import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile_stats.freezed.dart';

/// The profile's detailed statistics panel, for one rating category or across
/// all of them.
///
/// Everything is derived from finished games — nothing is stored and nothing is
/// estimated. A figure that cannot be answered is null, never zero: "never
/// rated" and "rated 1500" are different facts, and only one of them is true of
/// a new account.
@Freezed(fromJson: false, toJson: false)
abstract class ProfileStats with _$ProfileStats {
  const factory ProfileStats({
    int? rating,

    /// Glicko-2 rating deviation.
    int? deviation,
    required bool isProvisional,

    /// Rating gained or lost over the last twelve rated games.
    int? progressionLast12,
    required ProfileGamesBreakdown games,
    required ProfileResults results,
    required ProfileExtremes extremes,
    required List<ProfileStatGame> bestVictories,
    required List<ProfileStatGame> worstDefeats,
  }) = _ProfileStats;

  const ProfileStats._();

  /// Whether there is anything at all to draw. A profile with no finished games
  /// gets the empty state, not a panel of zeros.
  bool get hasGames => games.total > 0;
}

/// How the games divide. The three buckets are disjoint and sum to [total], so
/// their percentages add to a hundred — a tournament game is rated, but counted
/// once, as a tournament game.
@Freezed(fromJson: false, toJson: false)
abstract class ProfileGamesBreakdown with _$ProfileGamesBreakdown {
  const factory ProfileGamesBreakdown({
    required int total,

    /// Staked games outside a tournament.
    required int rated,
    required int tournament,
    required int casual,

    /// Engaged play time — idle time in a slow game never counted toward it.
    required Duration timePlayed,
  }) = _ProfileGamesBreakdown;
}

@Freezed(fromJson: false, toJson: false)
abstract class ProfileResults with _$ProfileResults {
  const factory ProfileResults({
    required int wins,
    required int draws,
    required int losses,

    /// Losses settled because this player's connection stayed down. A subset of
    /// [losses], not a fourth outcome.
    required int disconnects,

    /// Mean opponent rating **as it stood after each game**, not as those
    /// opponents are rated today.
    int? averageOpponentRating,
  }) = _ProfileResults;
}

@Freezed(fromJson: false, toJson: false)
abstract class ProfileExtremes with _$ProfileExtremes {
  const factory ProfileExtremes({
    int? highestRating,

    /// Null when the peak predates the retained rating history — the figure can
    /// be known while the day it happened is not.
    DateTime? highestRatingAt,
    int? lowestRating,
    DateTime? lowestRatingAt,
    required int bestWinStreak,
    required int currentWinStreak,
    required int bestLossStreak,
    required int currentLossStreak,
    required int bestGamesInARow,
    required int currentGamesInARow,
    Duration? longestSession,
    Duration? averageSession,
  }) = _ProfileExtremes;
}

/// One game named in the best-victories / worst-defeats lists.
@Freezed(fromJson: false, toJson: false)
abstract class ProfileStatGame with _$ProfileStatGame {
  const factory ProfileStatGame({
    required String gameId,
    required String? opponentNickname,
    required int ratingDelta,
    required DateTime playedAt,
  }) = _ProfileStatGame;
}
