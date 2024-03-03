enum Piece {
  blackPawn('p'),
  blackRook('r'),
  blackKnight('n'),
  blackBishop('b'),
  blackQueen('q'),
  blackKing('k'),
  whitePawn('P'),
  whiteRook('R'),
  whiteKnight('N'),
  whiteBishop('B'),
  whiteQueen('Q'),
  whiteKing('K');

  const Piece(this.symbol);

  final String symbol;

  Piece get opposite => switch (this) {
        Piece.blackPawn => Piece.whitePawn,
        Piece.blackRook => Piece.whiteRook,
        Piece.blackKnight => Piece.whiteKnight,
        Piece.blackBishop => Piece.whiteBishop,
        Piece.blackQueen => Piece.whiteQueen,
        Piece.blackKing => Piece.whiteKing,
        Piece.whitePawn => Piece.blackPawn,
        Piece.whiteRook => Piece.blackRook,
        Piece.whiteKnight => Piece.blackKnight,
        Piece.whiteBishop => Piece.blackBishop,
        Piece.whiteQueen => Piece.blackQueen,
        Piece.whiteKing => Piece.blackKing,
      };

  factory Piece.fromSymbol(String symbol) {
    return values.firstWhere((element) => element.symbol == symbol,
        orElse: () => throw ArgumentError('Wrong symbol $symbol'));
  }
}
