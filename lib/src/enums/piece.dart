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
}
