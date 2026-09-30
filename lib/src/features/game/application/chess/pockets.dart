import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// The pieces each side holds in [fen], counted: white's in upper case and
/// black's in lower, as both engines write them — scalachess after the eighth
/// rank (`…/RNBQKBNR/Pp w`), bishop in brackets (`…/RNBQKBNR[Pp] w`). Null
/// when the FEN carries no hands at all: every variant but crazyhouse.
IMap<Piece, int>? pocketsOfFen(String fen) {
  final board = fen.trim().split(' ').first;
  final bracketed = _bracketed.firstMatch(board)?.group(1);
  final ranks = board.split('/');
  final hands = bracketed ?? (ranks.length > 8 ? ranks[8] : null);

  if (hands == null) return null;

  return _count(hands.split('').where(_pieceSymbols.contains));
}

/// The pieces each side holds on [game] — in [state], or in the position the
/// game is at. Empty for a variant without hands.
IMap<Piece, int> pocketsOfBishop(
  bishop.Game game, [
  bishop.BishopState? state,
]) {
  final hands = (state ?? game.state).hands;

  if (hands == null) return const IMapConst({});

  final pieces = game.variant.pieces;

  return _count([
    ...hands[bishop.Bishop.white].map((p) => pieces[p].symbol.toUpperCase()),
    ...hands[bishop.Bishop.black].map((p) => pieces[p].symbol.toLowerCase()),
  ]);
}

IMap<Piece, int> _count(Iterable<String> symbols) => symbols
    .map(Piece.fromSymbol)
    .fold(
      const IMapConst<Piece, int>({}),
      (counts, piece) => counts.update(piece, (n) => n + 1, ifAbsent: () => 1),
    );

final _bracketed = RegExp(r'\[([^\]]*)\]');
final _pieceSymbols = Piece.values.map((p) => p.symbol).toSet();
