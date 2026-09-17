import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_conclusion_reason.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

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

    /// How this round ended and whose decision it was — the round's own, so a
    /// replayed round is labelled with its ending, not the current one's.
    GameConclusionReason? conclusionReason,
    String? concludedBy,
  }) = _GameRound;
}
