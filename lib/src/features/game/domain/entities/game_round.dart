import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';

part 'game_round.freezed.dart';

/// One round of a game (rematch series) — enough to render the round-history
/// dropdown (result per round), the per-round result board, and the analysis
/// board's final-position fallback.
@Freezed(fromJson: false, toJson: false)
abstract class GameRound with _$GameRound {
  const factory GameRound({
    required int number,
    GameStatus? status,
    GameSide? winnerSide,
    String? fen,
  }) = _GameRound;
}
