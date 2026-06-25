import 'package:playchess2earn/src/features/game/integration/enums.dart';

/// One finished game in a user's profile history, expressed relative to that
/// user (their side, opponent and winnings). Mirrors the backend
/// `GameHistoryDto`, with the variant decoded to the shared [GameVariant] at
/// the data boundary. [winnerSide] is the side that won, or null for a draw.
class ProfileGame {
  const ProfileGame({
    required this.id,
    required this.variant,
    required this.timeBase,
    required this.timeIncrement,
    required this.opponentNickname,
    required this.opponentRating,
    required this.side,
    required this.winnerSide,
    required this.ratingDelta,
    required this.stake,
    required this.money,
    required this.playedAt,
  });

  final String id;
  final GameVariant variant;
  final int timeBase;
  final int timeIncrement;
  final String? opponentNickname;
  final int? opponentRating;
  final GameSide side;
  final GameSide? winnerSide;
  final int ratingDelta;
  final double stake;
  final double money;
  final DateTime playedAt;
}
