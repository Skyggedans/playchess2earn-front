/// A bundled mate-in-one for the landing's "Solve a puzzle" demo. There is no
/// puzzles backend, so these positions ship with the app — the board itself is
/// the real chessground widget, only the data is local.
typedef PuzzlePosition = ({String fen, String solvedFen});

/// A small rotation of mate-in-one positions the demo cycles through.
const List<PuzzlePosition> demoPuzzles = [
  (
    // White: Ra8# — a back-rank mate, Black king boxed in by its own pawns.
    fen: '6k1/5ppp/8/8/8/8/8/R6K w - - 0 1',
    solvedFen: 'R5k1/5ppp/8/8/8/8/8/7K b - - 1 1',
  ),
  (
    // White: Qe8# — the queen delivers back-rank mate down the e-file.
    fen: '6k1/5ppp/8/8/8/8/5PPP/4Q1K1 w - - 0 1',
    solvedFen: '4Q1k1/5ppp/8/8/8/8/5PPP/6K1 b - - 1 1',
  ),
];
