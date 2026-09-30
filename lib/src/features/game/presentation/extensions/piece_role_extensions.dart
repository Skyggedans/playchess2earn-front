import 'package:dartchess/dartchess.dart' as dc;
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

extension PieceRoleBoard on PieceRole {
  /// The board's name for this role.
  dc.Role get boardRole => switch (this) {
    .pawn => .pawn,
    .knight => .knight,
    .bishop => .bishop,
    .rook => .rook,
    .queen => .queen,
    .king => .king,
  };

  /// This role's piece for [side], as the game's own enum names it.
  Piece pieceFor(dc.Side side) {
    final letter = boardRole.letter;

    return Piece.fromSymbol(side == .white ? letter.toUpperCase() : letter);
  }
}

extension BoardRolePieceRole on dc.Role {
  /// The game's name for this board role.
  PieceRole get pieceRole => switch (this) {
    .pawn => .pawn,
    .knight => .knight,
    .bishop => .bishop,
    .rook => .rook,
    .queen => .queen,
    .king => .king,
  };
}
