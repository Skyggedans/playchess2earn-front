import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/chess/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

GameSide mapBishopColourToGameSide(bishop.Colour turn) => switch (turn) {
  0 => .white,
  1 => .black,
  _ => throw ArgumentError('Wrong turn value'),
};

bishop.Variant mapGameVariantToBishopVariant(GameVariant gameVariant) =>
    switch (gameVariant) {
      .classic => bishop.Variant.standard(),
      .chess960 => bishop.CommonVariants.chess960(),
      .antiChess => bishop.CommonVariants.antichess(),
      .atomic => bishop.CommonVariants.atomic().copyWith(
        name: atomicVariantName,
      ),
      // A pawn dropped on its second rank opens with two squares on lichess
      // and on the server; bishop's default ties the double step to a piece
      // that has never moved, and a dropped one has.
      .crazyHouse => bishop.CommonVariants.crazyhouse().copyWith(
        firstMoveOptions: bishop.FirstMoveOptions.ranks(
          [bishop.Bishop.rank2],
          [bishop.Bishop.rank7],
        ),
      ),
      .horde => bishop.CommonVariants.horde(),
      .kingOfTheHill => bishop.CommonVariants.kingOfTheHill(),
      .racingKings => bishop.CommonVariants.racingKings(),
      .threeCheck => bishop.CommonVariants.threeCheck(),
    };

/// [move] in the server's UCI, `P@e3`: the role in upper case whichever side
/// drops, where bishop's algebraic writes it in lower case.
String dropUciOf(bishop.Game game, bishop.DropMove move) =>
    '${game.variant.pieces[move.piece].symbol.toUpperCase()}'
    '@${game.size.squareName(move.to)}';

/// A drop's SAN as the server writes it: bishop leaves a pawn's letter out
/// (`@e3`), scalachess and lichess do not (`P@e3`).
String serverDropSanOf(String san) => san.startsWith('@') ? 'P$san' : san;

/// The name [legalMovesOf] knows bishop's atomic board by.
const atomicVariantName = 'Atomic Chess';

/// The moves the server would accept in this position.
///
/// bishop's own for every variant but atomic, where it keeps the standard
/// king's idea of check and lichess — and the server — do not: a king never
/// captures, so kings may touch and, once they do, nothing next to them can
/// be taken without blowing both up, which lifts every check; a capture that
/// explodes the other king wins whatever check the mover was in; a capture
/// next to one's own king is suicide. So for atomic the unfiltered moves are
/// tried on the board one by one and kept by those rules.
///
/// Three more rules bishop gets wrong, in any variant, are applied on top:
/// castling needs the rook still on its square (bishop keeps the right
/// after the rook is blown up), the king may not cross a square the other
/// side attacks (bishop misses it when the rook stands next to the king, as
/// in Chess960), and a pawn that left its back rank with two squares — a
/// horde pawn — gives no en passant.
List<bishop.Move> legalMovesOf(bishop.Game game) {
  final me = game.turn;
  final them = 1 - me;

  final moves = game.variant.name == atomicVariantName
      ? game
            .generatePlayerMoves(me, _unfiltered)
            .where((move) => _isAtomicLegal(game, move, me, them))
      : game.generateLegalMoves();

  return moves
      .where(
        (move) =>
            move is! bishop.StandardMove ||
            (_isCastlingSound(game, move, me, them) &&
                _isEnPassantSound(game, move)),
      )
      .toList();
}

bool _isCastlingSound(
  bishop.Game game,
  bishop.StandardMove move,
  int me,
  int them,
) {
  if (!move.castling) return true;

  final rook = game.board[move.castlingPieceSquare!];

  if (rook.isEmpty ||
      rook.colour != me ||
      rook.type != game.variant.pieceIndex('R')) {
    return false;
  }

  final size = game.size;
  final options = game.variant.castlingOptions;
  final isKingside =
      move.castlingDir == bishop.Castling.k ||
      move.castlingDir == bishop.Castling.bk;

  final targetFile = isKingside ? options.kTarget : options.qTarget;

  if (targetFile == null) return true;

  final fromFile = size.file(move.from);
  final rank = size.rank(move.from);
  final step = targetFile > fromFile ? 1 : -1;

  // Every square the king crosses, the destination included; the one it
  // stands on is bishop's to check.
  final crossed = Iterable<int>.generate(
    (targetFile - fromFile).abs(),
    (k) => size.square(fromFile + step * (k + 1), rank),
  );

  return crossed.every((square) => !game.isAttacked(square, them));
}

bool _isEnPassantSound(bishop.Game game, bishop.StandardMove move) {
  if (!move.enPassant) return true;

  final rank = game.size.rank(move.to);

  return rank != bishop.Bishop.rank2 && rank != bishop.Bishop.rank7;
}

bool _isAtomicLegal(bishop.Game game, bishop.Move move, int me, int them) {
  // A refused move still lands on the history; the undo is owed either way.
  final isMade = game.makeMove(move, false);

  try {
    if (!isMade) return false;

    final own = _kingSquare(game, me);

    if (own == null) return false;

    final enemy = _kingSquare(game, them);

    if (enemy == null || _areAdjacent(game, own, enemy)) return true;

    return !game.isAttacked(own, them);
  } finally {
    game.undo();
  }
}

int? _kingSquare(bishop.Game game, int player) {
  final square = game.state.royalSquares[player];

  if (square == bishop.Bishop.invalid) return null;

  final piece = game.board[square];

  return piece.colour == player && piece.type == game.variant.royalPiece
      ? square
      : null;
}

bool _areAdjacent(bishop.Game game, int a, int b) {
  final size = game.size;

  return (size.file(a) - size.file(b)).abs() <= 1 &&
      (size.rank(a) - size.rank(b)).abs() <= 1;
}

const _unfiltered = bishop.MoveGenParams(
  captures: true,
  quiet: true,
  castling: true,
  legal: false,
);

/// What is off the board, counted against the game's own start position —
/// a Chess960 rank, a horde — rather than the variant's. A kind the start
/// position never had (a promoted queen in horde) is simply not missing;
/// bishop's own count threw on it, and on the state of a finished game.
IMap<Piece, int> getCapturedPiecesFromBishop(
  bishop.Game bishopGame, [
  bishop.BishopState? state,
]) {
  final start = _countPieces(bishopGame.startPosition);
  final now = _countPieces(state?.fen(bishopGame) ?? bishopGame.fen);

  return IMap.fromEntries(
    start.entries
        .map((e) => MapEntry(e.key, e.value - (now[e.key] ?? 0)))
        .where((e) => e.value > 0),
  );
}

/// The pieces on the board in [fen]: the ranks only — a crazyhouse pocket,
/// written `[...]` by bishop, is not on the board — and a `~` marks a
/// promoted piece, not a kind of its own.
Map<Piece, int> _countPieces(String fen) {
  final ranks = fen.split(' ').first.replaceAll(_pocket, '');

  return ranks.split('').where(_isPiece).fold({}, (counts, symbol) {
    final piece = Piece.fromSymbol(symbol);

    return counts..update(piece, (n) => n + 1, ifAbsent: () => 1);
  });
}

final _pocket = RegExp(r'\[[^\]]*\]');
final _pieceSymbols = Piece.values.map((p) => p.symbol).toSet();

bool _isPiece(String symbol) => _pieceSymbols.contains(symbol);
