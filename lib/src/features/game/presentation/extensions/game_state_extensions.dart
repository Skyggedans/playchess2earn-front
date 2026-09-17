import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';

extension GameStateSeriesScore on GameState {
  /// The series score as the board shows it, `2 – 1`. A score no frame has
  /// carried yet reads as nil–nil rather than as nothing.
  String get seriesScore =>
      '${whitePlayerScore ?? 0} – ${blackPlayerScore ?? 0}';
}

extension GameStateForRound on GameState {
  /// This state as [round] left it: its status, winner and ending in place of
  /// the current round's. Null when the round list has not loaded — the game
  /// itself is then the best there is. A round that recorded no ending gets
  /// none, so its label comes from its status rather than from a reason that
  /// belongs to a later round.
  GameState forRound(GameRound? round) => round == null
      ? this
      : copyWith(
          status: round.status,
          winnerSide: round.winnerSide,
          conclusionReason: round.conclusionReason,
          concludedBy: round.concludedBy,
        );
}
