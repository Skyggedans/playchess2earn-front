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
    .blackPawn => .whitePawn,
    .blackRook => .whiteRook,
    .blackKnight => .whiteKnight,
    .blackBishop => .whiteBishop,
    .blackQueen => .whiteQueen,
    .blackKing => .whiteKing,
    .whitePawn => .blackPawn,
    .whiteRook => .blackRook,
    .whiteKnight => .blackKnight,
    .whiteBishop => .blackBishop,
    .whiteQueen => .blackQueen,
    .whiteKing => .blackKing,
  };

  factory Piece.fromSymbol(String symbol) {
    return values.firstWhere(
      (element) => element.symbol == symbol,
      orElse: () => throw ArgumentError('Wrong symbol $symbol'),
    );
  }
}
