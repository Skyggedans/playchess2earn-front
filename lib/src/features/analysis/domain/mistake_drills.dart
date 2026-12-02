import 'package:dartchess/dartchess.dart' show kInitialFEN;
import 'package:playchess2earn/src/features/analysis/domain/engine_line.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

/// One of the player's bad moves to find a better one for (EG-869): the move
/// as played, and the position it was played in.
typedef MistakeDrill = ({MoveAnalysis move, String fenBefore});

/// [side]'s mistakes and blunders in [moves], in the order played, each with
/// the position before it — the fen of the ply before, or [startFen] for the
/// first move of the game. Inaccuracies are left out, and so is a move the
/// stored analysis has no best move or no position for: there would be
/// nothing to find, or nowhere to find it.
List<MistakeDrill> mistakeDrillsOf(
  List<MoveAnalysis> moves,
  MoveSide side, {
  String startFen = kInitialFEN,
}) {
  final fenAfter = {for (final move in moves) move.ply: ?move.fen};

  return moves
      .where(
        (move) =>
            move.side == side &&
            move.bestMove != null &&
            (move.quality == .mistake || move.quality == .blunder),
      )
      .expand<MistakeDrill>(
        (move) => switch (move.ply == 1 ? startFen : fenAfter[move.ply - 1]) {
          final fen? => [(move: move, fenBefore: fen)],
          null => const [],
        },
      )
      .toList();
}

/// Whether [uci], played in [drill]'s position, is the engine's move — by
/// the move itself rather than its spelling, so a castle given king-to-rook
/// still counts.
bool isBestMoveOf(MistakeDrill drill, String uci) {
  final best = drill.move.bestMove;

  if (best == null) return false;

  if (best == uci) return true;

  final bestSan = sanOf(drill.fenBefore, best);

  return bestSan != null && bestSan == sanOf(drill.fenBefore, uci);
}
