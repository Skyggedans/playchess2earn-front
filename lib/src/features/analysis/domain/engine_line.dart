import 'package:dartchess/dartchess.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// The engine speaks UCI (`g8e7`); a player reads SAN (`Ne7`). These read an
/// engine move or line from the position it was found in.
///
/// The rules are the game's [GameVariant] when the caller knows it. Without
/// it they are read off the FEN itself: pockets are crazyhouse, a check count
/// is three-check, anything else is chess. A move those rules do not allow is
/// not guessed at.

/// The SAN of [uci] played from [fen], or null when either does not read or
/// the move is not legal there.
String? sanOf(String fen, String uci, {GameVariant? variant}) {
  final position = _positionOf(fen, variant);

  if (position == null) return null;

  return _play(position, uci)?.$2;
}

/// [ucis] played from [fen] as a numbered SAN line — `4… Ne7 5. g3 c6` from a
/// position with Black to move, `5. g3 c6` with White to move. The line stops
/// before the first move that does not read; null when not even the first one
/// does.
String? numberedLineOf(String fen, List<String> ucis, {GameVariant? variant}) {
  final moves = lineMovesOf(fen, ucis, variant: variant);

  return moves.isEmpty ? null : moves.join(' ');
}

/// [ucis] played from [fen], one label per move as a numbered line reads it —
/// `4… Ne7`, `5. g3`, `c6`. It stops before the first move that does not
/// read, so the k-th label is the k-th move of the line.
List<String> lineMovesOf(
  String fen,
  List<String> ucis, {
  GameVariant? variant,
}) {
  final start = _positionOf(fen, variant);

  if (start == null) return const [];

  // A cursor through the line, stopping at the first move that does not read.
  var position = start;
  final labels = <String>[];

  for (final uci in ucis) {
    final played = _play(position, uci);

    if (played == null) break;

    final (next, san) = played;

    if (position.turn == .white) {
      labels.add('${position.fullmoves}. $san');
    } else {
      labels.add(labels.isEmpty ? '${position.fullmoves}… $san' : san);
    }

    position = next;
  }

  return labels;
}

/// A position of an engine line as the board draws it — see [variationBoardOf].
typedef VariationBoard = ({
  String fen,
  Move? shown,
  Move? played,
  Move? lastMove,
});

/// What the board shows [step] moves into [line] from [fenBefore]: the
/// position, the move to draw as an arrow (the next one to play at step 0,
/// the one just played after that) and, at step 0, the move [played] in the
/// game instead, to draw beside it muted. [lastMove] is the move that led to
/// the position on a step into the line, and null at step 0, where the game's
/// own move did.
///
/// Null when the start does not read or the line does not reach [step].
VariationBoard? variationBoardOf({
  required String fenBefore,
  required List<String> line,
  required int step,
  String? played,
  GameVariant? variant,
}) {
  final start = _positionOf(fenBefore, variant);

  if (start == null || step < 0 || step > line.length) return null;

  if (step == 0) {
    final best = line.isEmpty ? null : _legal(start, line.first);

    return (
      fen: fenBefore,
      shown: best,
      played: played == null ? null : _legal(start, played),
      lastMove: null,
    );
  }

  // Walks the line up to [step], giving up at the first move that does not
  // read rather than showing a position the engine never meant.
  var position = start;
  Move? last;

  for (final uci in line.take(step)) {
    final move = _legal(position, uci);

    if (move == null) return null;

    position = position.play(move);
    last = move;
  }

  return (fen: position.fen, shown: last, played: null, lastMove: last);
}

Position? _positionOf(String fen, GameVariant? variant) {
  try {
    final setup = Setup.parseFen(fen);
    final rule = variant == null ? null : _ruleOf(variant);

    if (rule != null) return Position.setupPosition(rule, setup);

    if (setup.pockets != null) return Crazyhouse.fromSetup(setup);

    if (setup.remainingChecks != null) return ThreeCheck.fromSetup(setup);

    return Chess.fromSetup(setup);
  } on Object {
    return null;
  }
}

Rule _ruleOf(GameVariant variant) => switch (variant) {
  .antiChess => .antichess,
  .atomic => .atomic,
  .chess960 || .classic => .chess,
  .crazyHouse => .crazyhouse,
  .horde => .horde,
  .kingOfTheHill => .kingofthehill,
  .racingKings => .racingKings,
  .threeCheck => .threecheck,
};

Move? _legal(Position position, String uci) {
  final move = Move.parse(uci);

  return move != null && position.isLegal(move) ? move : null;
}

(Position, String)? _play(Position position, String uci) {
  final move = _legal(position, uci);

  if (move == null) return null;

  try {
    return position.makeSan(move);
  } on Object {
    return null;
  }
}
