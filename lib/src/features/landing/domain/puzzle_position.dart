/// The offline fallback for the landing's "Solve a puzzle" demo.
///
/// The demo runs on the public `GET /puzzles/demo` endpoint; these positions are
/// what it falls back to when that endpoint cannot be reached. A marketing page
/// has to render something, and a visitor should never meet a broken widget as
/// their first impression. Only the data is local — the board is the real
/// chessground widget either way.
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
