import 'package:dartchess/dartchess.dart' as dc;

/// A played move as the board highlights it: a drop (`P@e3` in the UCI, no
/// square it came from) by the square it landed on, any other move by its
/// two squares. Null when the move does not say enough — the board then
/// highlights nothing rather than something wrong.
dc.Move? boardMoveOf({String? from, String? to, String? uci}) {
  final isDrop = uci != null && uci.length == 4 && uci[1] == '@';

  if (isDrop) {
    final role = dc.Role.fromChar(uci[0]);
    final square = dc.Square.parse(uci.substring(2));

    return role == null || square == null
        ? null
        : dc.DropMove(to: square, role: role);
  }

  final origin =
      from ?? (uci != null && uci.length >= 4 ? uci.substring(0, 2) : null);
  final target =
      to ?? (uci != null && uci.length >= 4 ? uci.substring(2, 4) : null);
  final fromSquare = origin == null ? null : dc.Square.parse(origin);
  final toSquare = target == null ? null : dc.Square.parse(target);

  return fromSquare == null || toSquare == null
      ? null
      : dc.NormalMove(from: fromSquare, to: toSquare);
}
