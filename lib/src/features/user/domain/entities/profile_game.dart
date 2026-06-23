/// The outcome of a finished game, relative to the profile's user.
enum ProfileGameResult { win, loss, draw }

/// One finished game in a user's profile history, expressed relative to that
/// user (their side, opponent and winnings). Mirrors the backend
/// `GameHistoryDto`. [variant] is the raw backend name (e.g. `CLASSIC`,
/// `CRAZY_HOUSE`); the display mode is derived in the presentation layer.
class ProfileGame {
  const ProfileGame({
    required this.id,
    required this.variant,
    required this.timeBase,
    required this.timeIncrement,
    required this.opponentNickname,
    required this.opponentRating,
    required this.isWhite,
    required this.result,
    required this.ratingDelta,
    required this.stake,
    required this.money,
    required this.playedAt,
  });

  final String id;
  final String variant;
  final int timeBase;
  final int timeIncrement;
  final String? opponentNickname;
  final int? opponentRating;
  final bool isWhite;
  final ProfileGameResult result;
  final int ratingDelta;
  final double stake;
  final double money;
  final DateTime playedAt;
}
