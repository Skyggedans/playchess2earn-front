import 'package:flutter/foundation.dart';

/// The engine's line the analysis board shows in place of the game: the line
/// found for the analysed ply [ply], [step] of its moves into it.
///
/// Step 0 is the position before [ply] was played, with the engine's best
/// move drawn as an arrow and the move that was played beside it, muted. Step
/// k is the position after the line's first k moves, the k-th drawn.
///
/// It belongs to the board cursor: moving the cursor along the game (a move,
/// the graph, the |< < > >| pager, another round) leaves the line, so there is
/// always one way back to the game — the same controls that walk it.
@immutable
class AnalysisVariation {
  const AnalysisVariation({required this.ply, this.step = 0});

  final int ply;
  final int step;

  @override
  bool operator ==(Object other) =>
      other is AnalysisVariation && other.ply == ply && other.step == step;

  @override
  int get hashCode => Object.hash(ply, step);

  @override
  String toString() => 'AnalysisVariation(ply: $ply, step: $step)';
}
