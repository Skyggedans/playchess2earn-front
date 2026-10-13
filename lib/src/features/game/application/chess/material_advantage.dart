import 'package:dartchess/dartchess.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// Which side has more material on the board, and by how many points.
typedef MaterialAdvantage = ({GameSide side, int points});

/// The usual piece values; the king is not material.
const _pointsPerRole = {
  Role.pawn: 1,
  Role.knight: 3,
  Role.bishop: 3,
  Role.rook: 5,
  Role.queen: 9,
  Role.king: 0,
};

/// The material lead in [fen] (`+N` beside the leader's captures), or null
/// when the sides are level — and always in crazyhouse, where captures come
/// back into play, and horde, which starts lopsided by design.
///
/// Counted off the board rather than the captures, so a promoted pawn counts
/// as the piece it became.
MaterialAdvantage? materialAdvantageOf({
  required String fen,
  required GameVariant variant,
}) {
  if (variant == .crazyHouse || variant == .horde) return null;

  final Board board;

  try {
    board = Board.parseFen(fen.split(' ').first);
  } on FenException {
    return null;
  }

  int pointsOf(Side side) => board
      .materialCount(side)
      .entries
      .fold(0, (sum, entry) => sum + _pointsPerRole[entry.key]! * entry.value);

  final lead = pointsOf(.white) - pointsOf(.black);

  if (lead == 0) return null;

  return (side: lead > 0 ? .white : .black, points: lead.abs());
}
