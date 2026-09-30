/// The part of a FEN two engines are expected to agree on: the eight ranks
/// and the side to move.
///
/// The server's FEN is scalachess's, the client's is bishop's, and they spell
/// the rest differently — castling rights (X-FEN against Shredder for
/// Chess960), the en-passant square (scalachess writes it only when a capture
/// is on), the crazyhouse pocket (a ninth `/` segment against `[...]` inside
/// the eighth), the `~` on a promoted piece, three-check's tally. None of it
/// says where the pieces are, so none of it is compared here; the pockets are
/// compared on their own, as counts (`pocketsOfFen`).
String boardOf(String fen) {
  final fields = fen.trim().split(' ');
  final ranks = fields.first.split('/').take(8);
  final board = ranks.join('/').replaceAll(_pocket, '').replaceAll('~', '');
  final sideToMove = fields.length > 1 ? fields[1] : '';

  return '$board $sideToMove';
}

final _pocket = RegExp(r'\[[^\]]*\]');
