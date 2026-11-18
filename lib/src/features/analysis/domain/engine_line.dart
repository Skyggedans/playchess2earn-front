import 'package:dartchess/dartchess.dart';

/// The engine speaks UCI (`g8e7`); a player reads SAN (`Ne7`). These read an
/// engine move or line from the position it was found in.
///
/// The analysis does not carry its variant, so the rules are read off the FEN
/// itself: pockets are crazyhouse, a check count is three-check, anything else
/// is chess. A move those rules do not allow is not guessed at.

/// The SAN of [uci] played from [fen], or null when either does not read or
/// the move is not legal there.
String? sanOf(String fen, String uci) {
  final position = _positionOf(fen);

  if (position == null) return null;

  return _play(position, uci)?.$2;
}

/// [ucis] played from [fen] as a numbered SAN line — `4… Ne7 5. g3 c6` from a
/// position with Black to move, `5. g3 c6` with White to move. The line stops
/// before the first move that does not read; null when not even the first one
/// does.
String? numberedLineOf(String fen, List<String> ucis) {
  final start = _positionOf(fen);

  if (start == null) return null;

  // A cursor through the line, stopping at the first move that does not read.
  var position = start;
  final parts = <String>[];

  for (final uci in ucis) {
    final played = _play(position, uci);

    if (played == null) break;

    final (next, san) = played;

    if (position.turn == .white) {
      parts.add('${position.fullmoves}. $san');
    } else {
      parts.add(parts.isEmpty ? '${position.fullmoves}… $san' : san);
    }

    position = next;
  }

  return parts.isEmpty ? null : parts.join(' ');
}

Position? _positionOf(String fen) {
  try {
    final setup = Setup.parseFen(fen);

    if (setup.pockets != null) return Crazyhouse.fromSetup(setup);

    if (setup.remainingChecks != null) return ThreeCheck.fromSetup(setup);

    return Chess.fromSetup(setup);
  } on Object {
    return null;
  }
}

(Position, String)? _play(Position position, String uci) {
  final move = Move.parse(uci);

  if (move == null || !position.isLegal(move)) return null;

  try {
    return position.makeSan(move);
  } on Object {
    return null;
  }
}
