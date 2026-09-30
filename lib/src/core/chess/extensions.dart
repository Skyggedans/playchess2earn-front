import 'package:bishop/bishop.dart';

extension Fen on BishopState {
  // This method is copy pasted from BishopGame class, which provides a FEN for
  // current state only due to design flaw, to be able to obtain a FEN for a
  // particular state in game history
  String fen(Game game) {
    assert(board.length == game.variant.boardSize.numIndices);
    String fen = '';
    int empty = 0;

    void addEmptySquares() {
      if (empty > 0) {
        fen = '$fen$empty';
        empty = 0;
      }
    }

    for (int i = 0; i < game.variant.boardSize.v; i++) {
      for (int j = 0; j < game.variant.boardSize.h; j++) {
        final int s = (i * game.variant.boardSize.h * 2) + j;
        final Square sq = board[s];
        if (sq.isEmpty) {
          empty++;
        } else {
          if (empty > 0) addEmptySquares();
          String char = game.variant.pieces[sq.type].char(sq.colour);
          if (game.variant.outputOptions.showPromoted && sq.hasInternalType) {
            char += '~';
          }
          fen = '$fen$char';
        }
      }
      if (empty > 0) addEmptySquares();
      if (i < game.variant.boardSize.v - 1) fen = '$fen/';
    }
    if (game.variant.handsEnabled) {
      fen = '$fen[${_handString(game)}]';
    }
    if (game.variant.gatingMode == .flex) {
      final String whiteGate = gates![Bishop.white]
          .map((p) => game.variant.pieces[p].symbol.toUpperCase())
          .join('');
      final String blackGate = gates![Bishop.black]
          .map((p) => game.variant.pieces[p].symbol.toLowerCase())
          .join('');
      fen = '$fen[$whiteGate$blackGate]';
    }
    if (game.variant.gatingMode == .fixed) {
      String whiteGate = gates![Bishop.white]
          .map((p) => game.variant.pieces[p].symbol.toUpperCase())
          .join('');
      String blackGate = gates![Bishop.black]
          .map((p) => game.variant.pieces[p].symbol.toLowerCase())
          .join('');
      // replaces dots with numbers
      String processGate(String g) {
        String o = '';
        int n = 0;
        for (final String c in g.split('')) {
          if (c == '.') {
            n++;
          } else {
            if (n > 0) {
              o = '$o$n';
              n = 0;
            }
            o = '$o$c';
          }
        }
        if (n > 0) {
          o = '$o$n';
        }
        return o;
      }

      whiteGate = processGate(whiteGate);
      blackGate = processGate(blackGate);

      fen = '$blackGate/$fen/$whiteGate';
    }
    final String turnStr = turn == Bishop.white ? 'w' : 'b';
    String castling = this.castlingRights.formatted;
    if (game.variant.outputOptions.castlingFormat == .shredder) {
      castling = replaceMultiple(
        castling,
        Castling.symbols.keys.toList(),
        game.castlingFileSymbols,
      );
    }
    if (game.variant.outputOptions.virginFiles) {
      final String whiteVFiles = virginFiles[Bishop.white]
          .map((e) => fileSymbol(e).toUpperCase())
          .join('');
      final String blackVFiles = virginFiles[Bishop.black]
          .map((e) => fileSymbol(e))
          .join('');
      castling = '$castling$whiteVFiles$blackVFiles';
    }
    final String ep = epSquare != null ? game.size.squareName(epSquare!) : '-';
    String aux = '';
    if (game.variant.gameEndConditions.hasCheckLimit) {
      aux = ' +${checks[Bishop.white]}+${checks[Bishop.black]}';
    }
    fen = '$fen $turnStr $castling $ep $halfMoves $fullMoves$aux';
    return fen;
  }

  /// This state's hands — `game.handString` is the game's current ones, and
  /// a position from the history held today's pieces in hand. White's in
  /// upper case first, as bishop writes them.
  String _handString(Game game) {
    final pieces = game.variant.pieces;

    return [
      ...hands![Bishop.white].map((p) => pieces[p].symbol.toUpperCase()),
      ...hands![Bishop.black].map((p) => pieces[p].symbol.toLowerCase()),
    ].join();
  }
}
