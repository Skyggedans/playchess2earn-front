import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';

part 'profile_game.freezed.dart';

/// One finished game in a user's profile history, expressed relative to that
/// user (their side, opponent and winnings). Mirrors the backend
/// `GameHistoryDto`, with the variant decoded to the shared [GameVariant] at
/// the data boundary. [winnerSide] is the side that won, or null for a draw.
@Freezed(fromJson: false, toJson: false)
abstract class ProfileGame with _$ProfileGame {
  const factory ProfileGame({
    required String id,
    required GameVariant variant,
    required GameSpeedClass speed,
    required int timeBase,
    required int timeIncrement,
    required String? opponentNickname,
    required int? opponentRating,
    required GameSide side,
    required GameSide? winnerSide,
    required int ratingDelta,
    required double stake,
    required double money,
    required DateTime playedAt,
  }) = _ProfileGame;
}
